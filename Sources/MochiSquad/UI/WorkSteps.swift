import SwiftUI

/// While a turn runs: what the agent is doing right now, step by step, instead of bare typing dots.
/// Collapsed to the latest steps; "All steps" shows the whole round.
struct WorkingBlock: View {
    let name: String
    /// The round running now; nil or a squad round shows only the line "Working …".
    let turn: WorkTurn?
    @State private var expanded = false
    @Environment(\.accessibilityReduceMotion) private var still

    static let collapsed = 3

    var body: some View {
        let steps = turn.map { $0.team ? [] : $0.steps } ?? []
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                TimelineView(.periodic(from: .now, by: 0.35)) { context in
                    let step = still ? 1 : Int(context.date.timeIntervalSinceReferenceDate / 0.35) % 3
                    HStack(spacing: 4) {
                        ForEach(0..<3, id: \.self) { index in
                            Circle().fill(Color(white: index == step ? 0.85 : 0.45)).frame(width: 5, height: 5)
                        }
                    }
                }
                Text(t("\(name) is working …", "\(name) arbeitet …")).font(.system(size: 13, weight: .medium)).foregroundStyle(Desk.dim)
                Spacer(minLength: 0)
                if steps.count > Self.collapsed {
                    Button {
                        withAnimation(.easeOut(duration: 0.15)) { expanded.toggle() }
                    } label: {
                        Label(expanded ? t("Fewer", "Weniger") : t("All steps (\(steps.count))", "Alle Schritte (\(steps.count))"),
                              systemImage: expanded ? "chevron.up" : "chevron.down")
                    }.buttonStyle(.press).font(.system(size: 12)).foregroundStyle(Desk.faint)
                }
            }
            if !steps.isEmpty {
                StepList(steps: expanded ? steps : Array(steps.suffix(Self.collapsed)), latest: steps.last?.id)
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 11).frame(maxWidth: 560, alignment: .leading)
        .background(Desk.incoming, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(t(name + " is working", name + " arbeitet"))
    }
}

/// Under a finished answer: "N steps", opened on a click.
struct StepsSummary: View {
    let turn: WorkTurn
    @State private var open = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button {
                withAnimation(.easeOut(duration: 0.15)) { open.toggle() }
            } label: {
                Label(turn.steps.count == 1 ? t("1 step", "1 Schritt") : t("\(turn.steps.count) steps", "\(turn.steps.count) Schritte"),
                      systemImage: open ? "chevron.down" : "chevron.right")
            }.buttonStyle(.press).font(.system(size: 12)).foregroundStyle(Desk.faint)
            if open {
                StepList(steps: turn.steps, latest: nil).padding(.leading, 4)
            }
        }.padding(.top, 4).padding(.leading, 6)
    }
}

/// The steps as quiet lines with a small symbol; the newest one is a little brighter.
private struct StepList: View {
    let steps: [WorkStep]
    let latest: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            ForEach(steps) { step in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Image(systemName: step.symbol).font(.system(size: 10.5)).frame(width: 14)
                    Text(step.label).font(.system(size: 12.5)).italic(step.isThought).lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .foregroundStyle(step.id == latest ? Desk.text.opacity(0.85) : Desk.dim)
            }
        }
    }
}

/// The user's messages that the client's history does not show yet, each with its state.
struct OutboxBubbles: View {
    let agent: Agent
    @ObservedObject var outbox: ChatOutbox
    let resend: (ChatOutbox.Entry) -> Void

    var body: some View {
        ForEach(outbox.entries(for: agent.id)) { entry in
            VStack(alignment: .trailing, spacing: 4) {
                HStack {
                    Spacer(minLength: 120)
                    Text(Attachments.split(entry.text.replacingOccurrences(of: RelayedMessage.neutralMark, with: "")).text)
                        .font(.system(size: 15)).foregroundStyle(Desk.text).lineSpacing(4)
                        .padding(.horizontal, 16).padding(.vertical, 10)
                        .background(Desk.bubble.opacity(entry.state == .delivered ? 1 : 0.6), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                state(entry)
            }.frame(maxWidth: .infinity, alignment: .trailing)
        }
    }

    @ViewBuilder private func state(_ entry: ChatOutbox.Entry) -> some View {
        HStack(spacing: 6) {
            switch entry.state {
            case .waiting:
                Image(systemName: "clock")
                Text(t("Waiting until \(agent.name) is free", "Wartet, bis \(agent.name) frei ist"))
            case .delivered:
                Image(systemName: "checkmark")
                Text(t("Delivered", "Zugestellt"))
            case .failed:
                Image(systemName: "exclamationmark.circle").foregroundStyle(Desk.warning)
                Text(t("Not delivered: the session ended", "Nicht zugestellt: Die Sitzung wurde beendet"))
                Button(t("Send again", "Erneut senden")) { resend(entry) }.buttonStyle(.press).foregroundStyle(Desk.accent)
                Button(t("Remove", "Entfernen")) { outbox.remove(entry.id) }.buttonStyle(.press)
            }
        }
        .font(.system(size: 11.5)).foregroundStyle(Desk.faint).padding(.trailing, 6)
        .accessibilityElement(children: .combine)
    }
}
