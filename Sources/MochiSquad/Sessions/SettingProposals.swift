import Foundation
import MochiLink

/// A change of a setting the coordinator proposed. The app itself words what changes ("Model of Nora: Opus 5.5 →
/// Sonnet 5.5"); the coordinator only adds why. Nothing changes before the user's "Apply", and only if the setting
/// still has the value the card showed. Full access and computer use are not among them: those stay the user's own
/// decision in the agent's settings (full access through its own request).
struct SettingProposal: Identifiable, Equatable {
    enum Key: String, CaseIterable {
        // The app
        case language, dictation, onlineDictation = "online_dictation", stayAwake = "stay_awake", whenPlanUsedUp = "when_plan_used_up",
             programOutput = "program_output"
        // An agent
        case provider, model, effort, access, job, instructions, character

        var forAgent: Bool { [.provider, .model, .effort, .access, .job, .instructions, .character].contains(self) }
    }

    let id: String
    let project: String
    let key: Key
    /// The agent the change is for (agent keys only).
    let agent: UUID?
    let before: String
    let after: String
    /// What the card says changes, worded by the app.
    let change: String
    /// The coordinator's reason, as it wrote it.
    let reason: String
    let time: Date

    var approvalID: String { "setting-" + id }

    struct Refusal: Error, Equatable { let reason: String }

    /// Checks the coordinator's request against what the setting can be, and words it.
    @MainActor static func make(_ args: [String: String], project: URL, settings: SettingsStore, agents: AgentStore)
        -> Result<SettingProposal, Refusal> {
        guard let key = Key(rawValue: args["setting"] ?? "") else {
            return .failure(Refusal(reason: "Unknown setting. Use one of: " + Key.allCases.map(\.rawValue).joined(separator: ", ")
                                    + ". Full access and computer use are changed by the user only."))
        }
        let value = (args["value"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let reason = String((args["reason"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines).prefix(300))
        guard !value.isEmpty else { return .failure(Refusal(reason: "Give the new value.")) }
        let id = String(UUID().uuidString.prefix(8)).lowercased()
        func made(_ agent: UUID?, _ before: String, _ after: String, _ change: String) -> Result<SettingProposal, Refusal> {
            guard before != after else { return .failure(Refusal(reason: "That is already the setting.")) }
            return .success(SettingProposal(id: id, project: project.path, key: key, agent: agent, before: before, after: after,
                                            change: change, reason: reason, time: Date()))
        }
        func onOff(_ text: String) -> String? { ["on", "yes", "true"].contains(text.lowercased()) ? "on" : ["off", "no", "false"].contains(text.lowercased()) ? "off" : nil }
        func word(_ state: String) -> String { state == "on" ? t("on", "an") : t("off", "aus") }

        if !key.forAgent {
            let s = settings.value
            switch key {
            case .language:
                guard let language = Language(rawValue: value.lowercased()) else { return .failure(Refusal(reason: "language is 'en' or 'de'.")) }
                return made(nil, settings.language.rawValue, language.rawValue,
                            t("App language: \(settings.language.title) → \(language.title)", "Sprache der App: \(settings.language.title) → \(language.title)"))
            case .dictation:
                guard let language = Language(rawValue: value.lowercased()) else { return .failure(Refusal(reason: "dictation is 'en' or 'de'.")) }
                let now = s.dictation ?? settings.language.rawValue
                return made(nil, now, language.rawValue, t("Dictation language: \(Language(rawValue: now)?.title ?? now) → \(language.title)",
                                                           "Sprache beim Diktieren: \(Language(rawValue: now)?.title ?? now) → \(language.title)"))
            case .onlineDictation, .stayAwake, .programOutput:
                guard let state = onOff(value) else { return .failure(Refusal(reason: "Use 'on' or 'off'.")) }
                let now = (key == .onlineDictation ? s.serverDictation : key == .stayAwake ? s.alwaysAwake : s.showConsole) == true ? "on" : "off"
                let name = key == .onlineDictation ? t("Online dictation (Apple's servers)", "Online-Diktat (Server von Apple)")
                    : key == .stayAwake ? t("Keep the Mac awake while the app is open", "Mac wach halten, solange die App offen ist")
                    : t("Show the program output", "Programmausgabe anzeigen")
                return made(nil, now, state, name + ": " + word(now) + " → " + word(state))
            case .whenPlanUsedUp:
                guard let mode = Fallback(rawValue: value.lowercased()) else { return .failure(Refusal(reason: "Use 'ask', 'auto' or 'off'.")) }
                return made(nil, s.fallbackMode.rawValue, mode.rawValue,
                            t("When a plan is used up: \(s.fallbackMode.title) → \(mode.title)", "Wenn ein Abo aufgebraucht ist: \(s.fallbackMode.title) → \(mode.title)"))
            default: break
            }
        }
        guard let agent = agents.agents(in: project).first(where: { $0.id.uuidString == args["agent"] || $0.name.lowercased() == args["agent"]?.lowercased() }),
              agent.archived != true else {
            return .failure(Refusal(reason: "Name an agent of this squad (its id from list_agents or its name)."))
        }
        let of = { (text: String) in t("\(text) of \(agent.name)", "\(text) von \(agent.name)") }
        switch key {
        case .provider:
            guard let provider = Provider(rawValue: value.lowercased()) else { return .failure(Refusal(reason: "provider is 'claude' or 'codex'.")) }
            return made(agent.id, agent.provider.rawValue, provider.rawValue, of(t("Provider", "Anbieter")) + ": " + agent.provider.brand + " → " + provider.brand)
        case .model:
            guard agent.provider.models(account: agent.account).contains(value) else {
                return .failure(Refusal(reason: "Unknown model for this agent's provider. Use an id from list_models."))
            }
            return made(agent.id, agent.model, value, of(t("Model", "Modell")) + ": " + agent.provider.label(for: agent.model, account: agent.account)
                        + " → " + agent.provider.label(for: value, account: agent.account))
        case .effort:
            let choices = agent.provider.efforts(for: agent.model, account: agent.account)
            guard value == "auto" || choices.contains(value) else { return .failure(Refusal(reason: "Use 'auto' or one of: " + choices.joined(separator: ", ") + ".")) }
            let next = value == "auto" ? "" : value
            return made(agent.id, agent.effort, next, of(t("Reasoning depth", "Denktiefe")) + ": " + (agent.effort.isEmpty ? "auto" : agent.effort) + " → " + value)
        case .access:
            guard let access = Agent.Access(rawValue: value.lowercased()), access != .full else {
                return .failure(Refusal(reason: "access is 'read' or 'edit'. Full access is requested with create_agent's flow and confirmed by the user."))
            }
            return made(agent.id, agent.access.rawValue, access.rawValue, of(t("Rights", "Rechte")) + ": " + agent.access.title + " → " + access.title)
        case .job, .instructions, .character:
            let limit = key == .job ? 60 : key == .character ? 200 : 4000
            guard value.count <= limit else { return .failure(Refusal(reason: "At most \(limit) characters.")) }
            let now = key == .job ? agent.job : key == .character ? agent.persona : agent.instructions
            let name = key == .job ? t("Job", "Job") : key == .character ? t("Character", "Charakter") : t("Tasks", "Aufgaben")
            return made(agent.id, now, value, of(name) + ": " + (key == .instructions ? t("new text", "neuer Text") : "„" + value + "“"))
        default:
            return .failure(Refusal(reason: "Unknown setting."))
        }
    }

    /// As a question for the phone and the messengers: Apply or No. Rights and provider are decided in the app only
    /// (no quick answer from the lock screen). New tasks carry the whole new and previous text and get no quick
    /// answer either: permanent instructions are read before they change (B24). Too long to travel whole, the phone
    /// marks the card shortened and the Mac decides.
    func approval(coordinator name: String, avatar: String) -> Approval {
        let quick = key != .access && key != .provider && key != .instructions
        let texts = key == .instructions
            ? "\n\n" + t("New text:", "Neuer Text:") + "\n" + after + "\n\n" + t("Previous text:", "Bisheriger Text:") + "\n" + (before.isEmpty ? "–" : before)
            : ""
        return Approval(id: approvalID, agent: name, avatar: avatar, permission: false,
                        context: change + (reason.isEmpty ? "" : "\n" + reason) + texts,
                        options: [.init(key: "apply", title: t("Apply", "Übernehmen"), allow: quick ? true : nil),
                                  .init(key: "no", title: t("No", "Nein"), allow: quick ? false : nil)],
                        time: time, title: t("\(name) suggests a change", "\(name) schlägt eine Änderung vor"))
    }
}

extension SessionManager {
    func proposeSetting(_ args: [String: String], in project: URL) -> [String: Any] {
        switch SettingProposal.make(args, project: project, settings: settings, agents: agents) {
        case .failure(let refusal): return ["error": refusal.reason]
        case .success(let proposal):
            addSettingProposal(proposal)
            return ["shown": "The user sees the change as a card with Apply and No: \(proposal.change). Nothing changes before Apply. "
                    + "Tell them in one short sentence why you suggest it."]
        }
    }

    /// "Apply": only if the setting still has the value the card showed. True when it was changed.
    @discardableResult
    func applySetting(_ id: String) -> Bool {
        guard let proposal = settingProposals.first(where: { $0.id == id }) else { return false }
        dropSettingProposal(id)
        guard Self.current(proposal.key, agent: proposal.agent, settings: settings, agents: agents) == proposal.before else {
            team.notice("⚙️ " + t("Not changed, the setting changed meanwhile: ", "Nicht geändert, die Einstellung hat sich inzwischen geändert: ")
                        + proposal.change, project: proposal.project)
            return false
        }
        switch proposal.key {
        case .language: settings.value.language = Language(rawValue: proposal.after)
        case .dictation: settings.value.dictation = proposal.after
        case .onlineDictation: settings.value.serverDictation = proposal.after == "on" ? true : nil
        case .stayAwake: settings.value.alwaysAwake = proposal.after == "on" ? true : nil
        case .programOutput: settings.value.showConsole = proposal.after == "on" ? true : nil
        case .whenPlanUsedUp: settings.value.fallback = proposal.after == Fallback.ask.rawValue ? nil : proposal.after
        case .provider, .model, .effort, .access, .job, .instructions, .character:
            guard let id = proposal.agent, var agent = agents.agent(id) else { return false }
            switch proposal.key {
            case .provider:
                // Like the editor: an extra plan belongs to one provider, so it is not carried over (B27).
                agent.provider = Provider(rawValue: proposal.after) ?? agent.provider
                agent.model = agent.provider.defaultModel()
                agent.effort = ""
                agent.account = nil
            case .model: agent.model = proposal.after
            case .effort: agent.effort = proposal.after
            case .access: agent.access = Agent.Access(rawValue: proposal.after) ?? agent.access
            case .job: agent.job = proposal.after
            case .instructions: agent.instructions = proposal.after
            case .character: agent.persona = proposal.after
            default: break
            }
            agents.save(agent)
        }
        team.notice("⚙️ " + t("Changed: ", "Geändert: ") + proposal.change, project: proposal.project)
        return true
    }

    func declineSetting(_ id: String) {
        guard let proposal = settingProposals.first(where: { $0.id == id }) else { return }
        dropSettingProposal(id)
        team.notice("⚙️ " + t("Not changed: ", "Nicht geändert: ") + proposal.change, project: proposal.project)
    }

    /// The setting's value now, in the form proposals use.
    static func current(_ key: SettingProposal.Key, agent id: UUID?, settings: SettingsStore, agents: AgentStore) -> String? {
        let s = settings.value
        switch key {
        case .language: return settings.language.rawValue
        case .dictation: return s.dictation ?? settings.language.rawValue
        case .onlineDictation: return s.serverDictation == true ? "on" : "off"
        case .stayAwake: return s.alwaysAwake == true ? "on" : "off"
        case .programOutput: return s.showConsole == true ? "on" : "off"
        case .whenPlanUsedUp: return s.fallbackMode.rawValue
        default:
            guard let id, let agent = agents.agent(id) else { return nil }
            switch key {
            case .provider: return agent.provider.rawValue
            case .model: return agent.model
            case .effort: return agent.effort
            case .access: return agent.access.rawValue
            case .job: return agent.job
            case .instructions: return agent.instructions
            case .character: return agent.persona
            default: return nil
            }
        }
    }
}
