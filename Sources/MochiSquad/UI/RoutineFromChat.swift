import SwiftUI

/// A task from a chat that should become a routine: the routines panel of `agent` opens with it filled in.
struct RoutineDraft: Equatable {
    let agent: UUID
    let task: String
}

/// The agent a chat's tasks go to, for "Save as routine" under the user's messages.
private struct RoutineAgentKey: EnvironmentKey { static let defaultValue: UUID? = nil }
extension EnvironmentValues {
    var routineAgent: UUID? {
        get { self[RoutineAgentKey.self] }
        set { self[RoutineAgentKey.self] = newValue }
    }
}

/// Under a message of the user: on hover, "Save as routine"; also in the context menu.
struct SaveAsRoutine: ViewModifier {
    let task: String
    let agent: UUID?
    @State private var hover = false

    func body(content: Content) -> some View {
        if let agent, !task.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            VStack(alignment: .trailing, spacing: 3) {
                content.contextMenu { Button(t("Save as routine", "Als Routine speichern")) { open(agent) } }
                Button { open(agent) } label: {
                    Label(t("Save as routine", "Als Routine speichern"), systemImage: "clock.arrow.circlepath")
                        .font(.system(size: 11.5)).foregroundStyle(Desk.dim).contentShape(Rectangle())
                }
                .buttonStyle(.plain).opacity(hover ? 1 : 0).frame(height: 15)
                .help(t("Have this done again and again, at a time you choose", "Das immer wieder erledigen lassen, zu einer Zeit deiner Wahl"))
                .accessibilityHidden(!hover)
            }
            .onHover { hover = $0 }
        } else {
            content
        }
    }

    private func open(_ agent: UUID) {
        AppState.shared.navigation.routineDraft = RoutineDraft(agent: agent, task: String(task.prefix(4000)))
    }
}

extension View {
    func saveAsRoutine(_ task: String, agent: UUID?) -> some View { modifier(SaveAsRoutine(task: task, agent: agent)) }
}
