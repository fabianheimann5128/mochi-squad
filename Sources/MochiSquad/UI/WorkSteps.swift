import SwiftUI

/// While a turn runs: what the agent is doing right now, step by step, instead of bare typing dots.
/// Collapsed to the latest steps; "All steps" shows the whole round.
struct WorkingBlock: View {
    let name: String
    var avatar: String? = nil
    /// The round running now; nil or a squad round shows only the line "Working …".
    let turn: WorkTurn?
    @State private var expanded = false
    @Environment(\.accessibilityReduceMotion) private var still

    static let collapsed = 3

    var body: some View {
        let steps = turn.map { $0.team ? [] : $0.steps } ?? []
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                if let avatar { BreathingAvatar(key: avatar, still: still) }
                Shimmer(text: t("\(name) is working …", "\(name) arbeitet …"), still: still)
                Spacer(minLength: 0)
                if steps.count > Self.collapsed {
                    Button {
                        withAnimation(still ? nil : .easeOut(duration: 0.18)) { expanded.toggle() }
                    } label: {
                        HStack(spacing: 5) {
                            // The count always shows: the label never gets cut in a narrow column.
                            Text(expanded ? t("Fewer", "Weniger") : t("All · \(steps.count)", "Alle · \(steps.count)")).fixedSize()
                            Image(systemName: "chevron.down").rotationEffect(.degrees(expanded ? 180 : 0))
                        }
                        .font(.system(size: 11.5, weight: .medium)).foregroundStyle(Desk.dim)
                        .padding(.horizontal, 10).frame(height: 24).background(Color.white.opacity(0.06), in: Capsule()).contentShape(Capsule())
                    }.buttonStyle(.press).help(t("All \(steps.count) steps", "Alle \(steps.count) Schritte")).layoutPriority(1)
                }
            }
            if !steps.isEmpty {
                StepList(steps: expanded ? steps : Array(steps.suffix(Self.collapsed)), latest: steps.last?.id, live: true, still: still,
                         full: expanded)
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 14).frame(maxWidth: 560, alignment: .leading)
        .background(Desk.incoming, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.white.opacity(0.06)) }
        .animation(still ? nil : .easeOut(duration: 0.25), value: steps.map(\.id))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(t(name + " is working", name + " arbeitet"))
    }
}

/// The agent's Mochi, gently breathing while it works.
private struct BreathingAvatar: View {
    let key: String
    let still: Bool
    @State private var up = false
    var body: some View {
        MochiAvatar(key: key, size: 24, round: true)
            .scaleEffect(up ? 1.06 : 0.96)
            .onAppear { if !still { withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) { up = true } } }
    }
}

/// "Lina is working …" with a soft light running across it.
private struct Shimmer: View {
    let text: String
    let still: Bool
    var body: some View {
        let label = Text(text).font(.system(size: 13.5, weight: .semibold))
        if still {
            label.foregroundStyle(Desk.dim)
        } else {
            TimelineView(.animation) { context in
                let phase = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1.8) / 1.8
                label.foregroundStyle(
                    LinearGradient(stops: [.init(color: Desk.dim, location: 0),
                                           .init(color: Desk.dim, location: max(0, phase * 1.6 - 0.45)),
                                           .init(color: Desk.text, location: max(0.001, phase * 1.6 - 0.3)),
                                           .init(color: Desk.dim, location: max(0.002, phase * 1.6 - 0.15)),
                                           .init(color: Desk.dim, location: 1)],
                                   startPoint: .leading, endPoint: .trailing))
            }
        }
    }
}

/// Under a finished answer: "N steps", opened on a click.
struct StepsSummary: View {
    let turn: WorkTurn
    @State private var open = false
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                withAnimation(still ? nil : .easeOut(duration: 0.18)) { open.toggle() }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "checkmark.circle").font(.system(size: 11))
                    Text(turn.steps.count == 1 ? t("1 step", "1 Schritt") : t("\(turn.steps.count) steps", "\(turn.steps.count) Schritte"))
                    Image(systemName: "chevron.right").font(.system(size: 9, weight: .semibold)).rotationEffect(.degrees(open ? 90 : 0))
                }.contentShape(Rectangle())
            }.buttonStyle(.press).font(.system(size: 12)).foregroundStyle(Desk.faint)
            if open {
                StepList(steps: turn.steps, latest: nil, live: false, still: still, full: true).padding(.leading, 2)
            }
        }.padding(.top, 6).padding(.leading, 6)
    }
}

/// The steps as a small timeline: finished ones with a tick, the one running now with a spinning ring.
private struct StepList: View {
    let steps: [WorkStep]
    let latest: String?
    let live: Bool
    /// "Reduce motion": no moving transitions, and the current step is marked without a spinner.
    var still = false
    /// The opened list: each step in full (up to four lines), its whole text also on hover.
    var full = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(steps.enumerated()), id: \.element.id) { index, step in
                let current = live && step.id == latest
                HStack(alignment: .top, spacing: 10) {
                    VStack(spacing: 0) {
                        marker(current: current)
                        if index < steps.count - 1 { Rectangle().fill(Color.white.opacity(0.09)).frame(width: 1).frame(maxHeight: .infinity) }
                    }.frame(width: 16)
                    HStack(alignment: .firstTextBaseline, spacing: 7) {
                        Image(systemName: step.symbol).font(.system(size: 10.5)).foregroundStyle(current ? Desk.accent : Desk.faint).frame(width: 13)
                        Text(Self.capitalized(step.label)).font(.system(size: 12.5, weight: current ? .medium : .regular)).italic(step.isThought)
                            .lineLimit(full ? 4 : 2).truncationMode(.middle)
                            .foregroundStyle(current ? Desk.text : Desk.dim)
                            .fixedSize(horizontal: false, vertical: true).help(Self.capitalized(step.label))
                    }.padding(.bottom, index < steps.count - 1 ? 9 : 0)
                }
                .transition(still ? .identity : .asymmetric(insertion: .opacity.combined(with: .move(edge: .bottom)), removal: .opacity))
            }
        }
    }

    @ViewBuilder private func marker(current: Bool) -> some View {
        if current && still {
            Circle().fill(Desk.accent).frame(width: 7, height: 7).frame(width: 16, height: 16)
        } else if current {
            ProgressView().controlSize(.mini).frame(width: 16, height: 16)
        } else {
            Image(systemName: "checkmark").font(.system(size: 7.5, weight: .bold)).foregroundStyle(Desk.success.opacity(0.9))
                .frame(width: 16, height: 16).background(Desk.success.opacity(0.13), in: Circle())
        }
    }

    static func capitalized(_ text: String) -> String { text.prefix(1).uppercased() + text.dropFirst() }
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
                        .background(Desk.bubble.opacity(entry.state == .delivered || entry.state == .unconfirmed ? 1 : 0.6), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .messageMenu(Attachments.split(entry.text.replacingOccurrences(of: RelayedMessage.neutralMark, with: "")).text, routineAgent: agent.id)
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
            case .typed:
                ProgressView().controlSize(.mini)
                Text(t("Handing over …", "Wird übergeben …"))
            case .delivered:
                Image(systemName: "checkmark")
                Text(t("Delivered", "Zugestellt"))
            case .failed:
                Image(systemName: "exclamationmark.circle").foregroundStyle(Desk.warning)
                Text(Self.failure(entry.reason, name: agent.name))
                Button(t("Send again", "Erneut senden")) { resend(entry) }.buttonStyle(.press).foregroundStyle(Desk.accent)
                Button(t("Remove", "Entfernen")) { outbox.remove(entry.id) }.buttonStyle(.press)
            case .unconfirmed:
                Image(systemName: "questionmark.circle").foregroundStyle(Desk.warning)
                Text(t("Not confirmed: the session ended before \(agent.name) showed it", "Nicht bestätigt: Die Sitzung endete, bevor \(agent.name) sie angezeigt hat"))
                Button(t("Send again", "Erneut senden")) { resend(entry) }.buttonStyle(.press).foregroundStyle(Desk.accent)
                Button(t("Remove", "Entfernen")) { outbox.remove(entry.id) }.buttonStyle(.press)
            }
        }
        .font(.system(size: 11.5)).foregroundStyle(Desk.faint).padding(.trailing, 6)
        .accessibilityElement(children: .combine)
    }

    static func failure(_ reason: ChatOutbox.Reason?, name: String) -> String {
        switch reason {
        case .otherSession?:
            return t("Not delivered: \(name) now runs another session, so it was not handed over there", "Nicht zugestellt: \(name) läuft inzwischen in einer anderen Sitzung, darum wurde sie dort nicht übergeben")
        case .quit?:
            return t("Not delivered: Mochi Squad was quit first", "Nicht zugestellt: Mochi Squad wurde vorher beendet")
        default:
            return t("Not delivered: the session ended", "Nicht zugestellt: Die Sitzung wurde beendet")
        }
    }
}
