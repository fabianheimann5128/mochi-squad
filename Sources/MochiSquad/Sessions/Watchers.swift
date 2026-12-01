import Foundation
import MochiLink

/// Places of the app the coordinator may open for the user while it explains them (tool show_in_app).
enum AppPlace: String, CaseIterable {
    case settings, skills, memory, watchers, services, marketplace, glossary, tour
    case runningTasks = "running_tasks"
}

/// A watcher the coordinator proposed: shown to the user as a card in one sentence; only "Start" creates it.
struct WatcherProposal: Identifiable, Equatable {
    let id: String
    let project: String
    let coordinator: UUID
    let sentence: String
    let condition: String
    let task: String
    var minutes: Int
    let web: Bool
    let time: Date

    /// The id it has as a question on the phone and the messengers.
    var approvalID: String { "watch-" + id }

    /// From the coordinator's tool call; nil with a reason when something is missing or out of bounds.
    struct Refusal: Error, Equatable { let reason: String }

    static func make(_ args: [String: String], project: String, coordinator: UUID) -> Result<WatcherProposal, Refusal> {
        func field(_ key: String, _ limit: Int) -> String? {
            let value = args[key]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return value.isEmpty || value.count > limit ? nil : value
        }
        guard let sentence = field("sentence", 240) else { return .failure(Refusal(reason: "Give one plain sentence for the user (at most 240 characters).")) }
        guard let condition = field("condition", 600) else { return .failure(Refusal(reason: "Name the condition in plain words (at most 600 characters).")) }
        guard let task = field("task", 2000) else { return .failure(Refusal(reason: "Say what to look at and what to do (at most 2000 characters).")) }
        guard let minutes = Int(args["minutes"] ?? ""), minutes >= Routine.Watch.minMinutes, minutes <= 1440 else {
            return .failure(Refusal(reason: "minutes must be between \(Routine.Watch.minMinutes) and 1440."))
        }
        let id = String(UUID().uuidString.prefix(8)).lowercased()
        return .success(WatcherProposal(id: id, project: project, coordinator: coordinator, sentence: sentence, condition: condition,
                                        task: task, minutes: Routine.Watch.choices.min { abs($0 - minutes) < abs($1 - minutes) } ?? minutes,
                                        web: args["web"]?.lowercased() == "yes", time: Date()))
    }

    var watch: Routine.Watch { Routine.Watch(condition: condition, minutes: minutes, cooldown: 6, night: true) }

    /// What the card shows on every channel: the sentence, then what is really stored and run (condition, task,
    /// rhythm, web), so the summary cannot stand in for another task (B13).
    var details: String {
        let note = watch.heavy ? ". " + t("Checks often; that uses your plan noticeably.", "Prüft oft; das verbraucht spürbar von deinem Abo.") : ""
        return sentence + "\n" + t("Condition: ", "Bedingung: ") + condition + "\n" + t("Task: ", "Auftrag: ") + task + "\n"
            + watch.rhythm + ", " + (web ? t("may use the web", "darf ins Internet") : t("no web", "ohne Internet")) + note
    }

    /// As a question for the phone and the messengers: Start or No. A quick answer (lock screen, messengers) only
    /// when the whole card fits the notification, as for a program's question; otherwise it is decided where it can
    /// be read whole.
    func approval(coordinator name: String, avatar: String) -> Approval {
        let quick = MessengerHub.fitsNotification(details)
        return Approval(id: approvalID, agent: name, avatar: avatar, permission: false, context: details,
                        options: [.init(key: "start", title: t("Start", "Starten"), allow: quick ? true : nil),
                                  .init(key: "no", title: t("No", "Nein"), allow: quick ? false : nil)],
                        time: time, title: t("\(name) suggests a watcher", "\(name) schlägt einen Beobachter vor"))
    }
}

extension SessionManager {
    func proposeWatcher(_ args: [String: String], in project: URL, by lead: Agent) -> [String: Any] {
        guard let coordinator = agents.coordinator(in: project) else { return ["error": "This project has no coordinator."] }
        switch WatcherProposal.make(args, project: project.path, coordinator: coordinator.id) {
        case .failure(let refusal): return ["error": refusal.reason]
        case .success(let proposal):
            addProposal(proposal)
            return ["shown": "The user sees your proposal as a card with Start and No and decides. Do not create it another way. "
                    + "Tell them in one short sentence what you proposed."]
        }
    }

    /// "Start": the watcher becomes a routine of the squad's coordinator, quiet, at the chosen interval. False if
    /// the proposal or the coordinator is gone.
    @discardableResult
    func startWatcher(_ id: String, minutes: Int? = nil) -> Bool {
        guard let proposal = watcherProposals.first(where: { $0.id == id }),
              let coordinator = agents.agent(proposal.coordinator), coordinator.archived != true else { dropProposal(id); return false }
        var routine = Routine(agent: coordinator)
        routine.task = proposal.task
        routine.trigger = .hours
        routine.quiet = true
        routine.allowWeb = proposal.web
        routine.active = true
        routine.watch = Routine.Watch(condition: proposal.condition, minutes: minutes ?? proposal.minutes, cooldown: 6, night: true)
        guard routines.save(routine, agent: coordinator) else { return false }
        dropProposal(id)
        team.notice("👀 " + t("Watcher started: ", "Beobachter gestartet: ") + proposal.sentence, project: proposal.project)
        return true
    }

    func declineWatcher(_ id: String) {
        guard let proposal = watcherProposals.first(where: { $0.id == id }) else { return }
        dropProposal(id)
        team.notice("👀 " + t("Watcher not started: ", "Beobachter nicht gestartet: ") + proposal.sentence, project: proposal.project)
    }
}
