import AppKit
import SwiftUI

/// A task from a chat that should become a routine: the routines panel of `agent` opens with it filled in.
struct RoutineDraft: Equatable {
    let agent: UUID
    let task: String
    /// Shown above the form: what the user should know about this draft (a cut task, several recipients).
    var note: String? = nil
}

/// A message on its way into another agent's input field ("Forward to").
struct ForwardDraft: Equatable {
    let agent: UUID
    let text: String
}

/// The agent a chat's tasks go to, for "Save as routine" on the user's messages.
private struct RoutineAgentKey: EnvironmentKey { static let defaultValue: UUID? = nil }
extension EnvironmentValues {
    var routineAgent: UUID? {
        get { self[RoutineAgentKey.self] }
        set { self[RoutineAgentKey.self] = newValue }
    }
}

/// Right click on a message: copy it, forward it to someone in the squad, and for own messages save it as a routine.
struct MessageMenu: ViewModifier {
    let text: String
    /// Own message: "Save as routine" is offered for the chat's agent.
    let routineAgent: UUID?
    /// Said with the routine draft (a squad message that went to several agents, for example).
    var routineNote: String? = nil

    func body(content: Content) -> some View {
        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            content
        } else {
            content.contextMenu { MessageMenuItems(text: text, routineAgent: routineAgent, routineNote: routineNote) }
        }
    }
}

/// What forwarding and routines take over at most; more is cut, and the user is told how much.
enum MessageLimits {
    static let forward = 8000
    static let routine = 4000

    /// The text and, if it had to be cut, a notice that says so.
    static func cut(_ text: String, to limit: Int) -> (text: String, notice: String?) {
        guard text.count > limit else { return (text, nil) }
        let left = text.count - limit
        return (String(text.prefix(limit)),
                t("Only the first \(limit) characters were taken over; the last \(left) are missing. Check the end before you send or save it.",
                  "Übernommen wurden nur die ersten \(limit) Zeichen; die letzten \(left) fehlen. Prüf das Ende, bevor du sendest oder speicherst."))
    }
}

private struct MessageMenuItems: View {
    let text: String
    let routineAgent: UUID?
    let routineNote: String?
    /// The squad on screen (also on the first launch, when nothing was chosen yet).
    @Environment(\.projectFolder) private var shownProject

    var body: some View {
        let state = AppState.shared
        let project = shownProject ?? state.navigation.project ?? state.settings.projects.first
        let peers = project.map { state.agents.agents(in: $0) } ?? []
        Button {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(text, forType: .string)
        } label: { Label(t("Copy message", "Nachricht kopieren"), systemImage: "doc.on.doc") }
        if !peers.isEmpty {
            Menu {
                ForEach(peers) { agent in
                    Button {
                        let taken = MessageLimits.cut(text, to: MessageLimits.forward)
                        state.navigation.forwardDraft = ForwardDraft(agent: agent.id, text: taken.text)
                        state.navigation.selection = .agent(agent.id)
                        if let notice = taken.notice { state.manager.notice = notice }
                    } label: { Text(agent.name) + Text("  " + agent.jobTitle).foregroundColor(.secondary) }
                }
            } label: { Label(t("Forward to", "Weiterleiten an"), systemImage: "arrowshape.turn.up.right") }
        }
        if let routineAgent {
            Divider()
            Button {
                let taken = MessageLimits.cut(text, to: MessageLimits.routine)
                state.navigation.routineDraft = RoutineDraft(agent: routineAgent, task: taken.text, note: [routineNote, taken.notice].compactMap { $0 }.joined(separator: " ").nilIfEmpty)
            } label: { Label(t("Save as routine", "Als Routine speichern"), systemImage: "clock.arrow.circlepath") }
        }
    }
}

extension View {
    func messageMenu(_ text: String, routineAgent: UUID?, routineNote: String? = nil) -> some View {
        modifier(MessageMenu(text: text, routineAgent: routineAgent, routineNote: routineNote))
    }
}

extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
