import AppKit
import SwiftUI

/// A task from a chat that should become a routine: the routines panel of `agent` opens with it filled in.
struct RoutineDraft: Equatable {
    let agent: UUID
    let task: String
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

    func body(content: Content) -> some View {
        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            content
        } else {
            content.contextMenu { MessageMenuItems(text: text, routineAgent: routineAgent) }
        }
    }
}

private struct MessageMenuItems: View {
    let text: String
    let routineAgent: UUID?

    var body: some View {
        let state = AppState.shared
        let peers = state.navigation.project.map { state.agents.agents(in: $0) } ?? []
        Button {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(text, forType: .string)
        } label: { Label(t("Copy message", "Nachricht kopieren"), systemImage: "doc.on.doc") }
        if !peers.isEmpty {
            Menu {
                ForEach(peers) { agent in
                    Button {
                        state.navigation.forwardDraft = ForwardDraft(agent: agent.id, text: String(text.prefix(8000)))
                        state.navigation.selection = .agent(agent.id)
                    } label: { Text(agent.name) + Text("  " + agent.jobTitle).foregroundColor(.secondary) }
                }
            } label: { Label(t("Forward to", "Weiterleiten an"), systemImage: "arrowshape.turn.up.right") }
        }
        if let routineAgent {
            Divider()
            Button {
                state.navigation.routineDraft = RoutineDraft(agent: routineAgent, task: String(text.prefix(4000)))
            } label: { Label(t("Save as routine", "Als Routine speichern"), systemImage: "clock.arrow.circlepath") }
        }
    }
}

extension View {
    func messageMenu(_ text: String, routineAgent: UUID?) -> some View { modifier(MessageMenu(text: text, routineAgent: routineAgent)) }
}
