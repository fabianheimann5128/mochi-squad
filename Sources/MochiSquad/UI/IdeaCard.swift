import SwiftUI

/// A suggestion the coordinator made on its own, in the team chat: "Do it", "Later" or "No".
struct IdeaCard: View {
    let idea: Idea
    let coordinator: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "lightbulb.fill").font(.system(size: 13)).foregroundStyle(Desk.accent)
                    .frame(width: 30, height: 30).background(Desk.accent.opacity(0.15), in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(t("\(coordinator) has an idea", "\(coordinator) hat eine Idee")).font(.system(size: 14.5, weight: .semibold))
                    Text(idea.agentName.isEmpty || idea.agentName == coordinator
                         ? t("Nothing happens until you say yes.", "Es passiert nichts, bis du Ja sagst.")
                         : t("\(idea.agentName) would do it. Nothing happens until you say yes.", "\(idea.agentName) würde es machen. Es passiert nichts, bis du Ja sagst."))
                        .font(.system(size: 12)).foregroundStyle(Desk.dim)
                }
            }
            Text(idea.text).font(.system(size: 13.5)).foregroundStyle(Desk.text).fixedSize(horizontal: false, vertical: true)
            // Exactly what "Do it" sends, so a harmless-looking question cannot hide a different task.
            Text(Pulse.handover(idea)).font(.system(size: 12.5)).foregroundStyle(Desk.dim).textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
                .padding(10).frame(maxWidth: .infinity, alignment: .leading)
                .background(Desk.pillSelected.opacity(0.5), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .accessibilityIdentifier("idea-task")
            HStack(spacing: 8) {
                choice(t("Do it", "Mach"), .yes, primary: true)
                choice(t("Later", "Später"), .later)
                choice(t("No", "Nein"), .no)
            }
        }
        .padding(18).frame(maxWidth: 560, alignment: .leading)
        .background(Desk.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Desk.accent.opacity(0.25)) }
    }

    private func choice(_ title: String, _ answer: Pulse.Answer, primary: Bool = false) -> some View {
        Button { AppState.shared.messengers.answer(idea: idea.id, answer) } label: {
            Text(title).font(.system(size: 13.5, weight: .semibold)).foregroundStyle(primary ? Color.white : Desk.text)
                .padding(.horizontal, 16).padding(.vertical, 8)
                .background(primary ? Desk.accent : Desk.pillSelected, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.press)
        .accessibilityIdentifier("idea-" + answer.rawValue)
    }
}
