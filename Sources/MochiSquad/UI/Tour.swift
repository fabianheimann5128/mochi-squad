import SwiftUI

/// The guided tour after setup: one part of the window after the other is lit, with a short note beside it,
/// "Next" and "Skip tour". It ends where the work begins: Mochi asks what the user is working on.
enum TourStep: Int, CaseIterable, Hashable {
    case coordinator, newAgent, processes, connectors, skills, memory, usage, idea, bug, settings, start

    var title: String {
        switch self {
        case .coordinator: return t("This is Mochi, your coordinator", "Das ist Mochi, dein Koordinator")
        case .newAgent: return t("New agents", "Neue Agenten")
        case .processes: return t("Processes", "Prozesse")
        case .connectors: return t("Connectors", "Konnektoren")
        case .skills: return t("Skills", "Skills")
        case .memory: return "Mochi Memory"
        case .usage: return t("Your plan", "Dein Abo")
        case .idea: return t("Missing something?", "Fehlt dir etwas?")
        case .bug: return t("Something does not work?", "Klappt etwas nicht?")
        case .settings: return t("Settings", "Einstellungen")
        case .start: return t("Let's hire your first agent", "Lass uns deinen ersten Agenten anstellen")
        }
    }

    var text: String {
        switch self {
        case .coordinator:
            return t("Tell Mochi what you need. Mochi hires agents for you and hands out the work.",
                     "Sag Mochi einfach, was du brauchst. Mochi stellt Agenten für dich an und verteilt die Arbeit.")
        case .newAgent:
            return t("Here you hire an agent yourself. Or simply ask Mochi to do it.",
                     "Hier stellst du selbst einen Agenten an. Oder du bittest einfach Mochi darum.")
        case .processes:
            return t("Here you see what your Mochis are working on right now.",
                     "Hier siehst du, woran deine Mochis gerade arbeiten.")
        case .connectors:
            return t("Services such as your calendar or e-mail that your agents may use.",
                     "Dienste wie Kalender oder E-Mail, die deine Agenten nutzen dürfen.")
        case .skills:
            return t("What your agents know how to do. Skills from Claude Code and Codex come in by themselves.",
                     "Was deine Agenten können. Skills aus Claude Code und Codex kommen von selbst dazu.")
        case .memory:
            return t("What your agents learn about you and your squads. You can read and correct everything.",
                     "Was deine Agenten über dich und deine Squads lernen. Du kannst alles lesen und korrigieren.")
        case .usage:
            return t("How much of your plan is used. You get a warning at 80 % and 95 %.",
                     "Wie viel von deinem Abo verbraucht ist. Bei 80 % und 95 % bekommst du einen Hinweis.")
        case .idea:
            return t("Suggest a feature here. Every idea is read.",
                     "Hier schlägst du eine Funktion vor. Jede Idee wird gelesen.")
        case .bug:
            return t("Report it here: the form on GitHub opens right away.",
                     "Melde es hier: Das Formular auf GitHub öffnet sich sofort.")
        case .settings:
            return t("Your iPhone, messengers, more plans and this tour, any time.",
                     "Dein iPhone, Messenger, weitere Abos und diese Tour, jederzeit.")
        case .start:
            return t("Mochi asks you what you are working on and suggests the right agents.",
                     "Mochi fragt dich, woran du arbeitest, und schlägt dir passende Agenten vor.")
        }
    }

    /// Shown once per Mac user after setup; Settings can start it again.
    static let doneKey = "tourDone"
}

/// Where each part of the window lies, collected for the tour.
struct TourAnchors: PreferenceKey {
    static let defaultValue = [TourStep: Anchor<CGRect>]()
    static func reduce(value: inout [TourStep: Anchor<CGRect>], nextValue: () -> [TourStep: Anchor<CGRect>]) {
        value.merge(nextValue()) { $1 }
    }
}

/// A tour mark that only some rows carry (the coordinator among the agents).
struct TourMark: ViewModifier {
    let step: TourStep?
    func body(content: Content) -> some View {
        if let step { content.tourAnchor(step) } else { content }
    }
}

extension View {
    /// Marks this view as the part of the window a tour step points at.
    func tourAnchor(_ step: TourStep) -> some View {
        anchorPreference(key: TourAnchors.self, value: .bounds) { [step: $0] }
    }
}

/// Dims the window, cuts out the current part and puts the note beside it. Without a part to point at
/// (the chat list is hidden, say) the note sits in the middle.
struct TourOverlay: View {
    let step: TourStep
    let anchors: [TourStep: Anchor<CGRect>]
    let next: () -> Void
    let skip: () -> Void

    private let bubbleWidth: CGFloat = 300

    var body: some View {
        GeometryReader { proxy in
            let spot = anchors[step].map { proxy[$0].insetBy(dx: -6, dy: -6) }
            ZStack(alignment: .topLeading) {
                // The window darkened with a hole where the lit part is. Clicks outside the note do nothing:
                // the tour is left only with its own buttons.
                Dimmer(hole: spot)
                    .fill(Color.black.opacity(0.6), style: FillStyle(eoFill: true))
                    .contentShape(Rectangle())
                    .onTapGesture {}
                if let spot {
                    RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Desk.accent, lineWidth: 2)
                        .frame(width: spot.width, height: spot.height).position(x: spot.midX, y: spot.midY)
                        .allowsHitTesting(false)
                }
                bubble.frame(width: bubbleWidth)
                    .position(place(near: spot, in: proxy.size))
            }
            .animation(.easeInOut(duration: 0.25), value: step)
        }
        .ignoresSafeArea()
        .transition(.opacity)
    }

    private var bubble: some View {
        VStack(alignment: .leading, spacing: 10) {
            if step == .start || step == .coordinator {
                MochiAvatar(key: MochiLook.coordinator.key, size: 44, round: true)
            }
            Text(step.title).font(.system(size: 15, weight: .semibold)).foregroundStyle(Desk.text)
                .fixedSize(horizontal: false, vertical: true)
            Text(step.text).font(.system(size: 13)).foregroundStyle(Desk.dim).lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                if step != .start {
                    Button(t("Skip tour", "Tour überspringen"), action: skip).buttonStyle(.plain)
                        .font(.system(size: 12.5)).foregroundStyle(Desk.faint)
                    Spacer(minLength: 0)
                    Text("\(step.rawValue + 1)/\(TourStep.allCases.count - 1)").font(.system(size: 11.5).monospacedDigit())
                        .foregroundStyle(Desk.faint)
                } else {
                    Spacer(minLength: 0)
                }
                Button(action: next) {
                    Text(step == .start ? t("Let's go", "Los geht's") : t("Next", "Weiter"))
                        .font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
                        .padding(.horizontal, 16).padding(.vertical, 7)
                        .background(Desk.accent, in: Capsule())
                }
                .buttonStyle(.plain).keyboardShortcut(.defaultAction)
                .accessibilityIdentifier("tour-next")
            }
            .padding(.top, 2)
        }
        .padding(16)
        .background(Desk.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Desk.edge) }
        .shadow(color: .black.opacity(0.35), radius: 18, y: 6)
    }

    /// Right of the lit part when there is room, otherwise left of it; vertically level with it, kept inside the window.
    private func place(near spot: CGRect?, in size: CGSize) -> CGPoint {
        guard let spot else { return CGPoint(x: size.width / 2, y: size.height / 2) }
        let half = bubbleWidth / 2, margin: CGFloat = 16, estimatedHeight: CGFloat = 170
        let right = spot.maxX + margin + half
        let x = right + half + margin <= size.width ? right : max(half + margin, spot.minX - margin - half)
        let y = min(max(spot.midY, estimatedHeight / 2 + margin), size.height - estimatedHeight / 2 - margin)
        return CGPoint(x: x, y: y)
    }
}

/// The whole window with a rounded hole: filled even-odd, the hole stays clear.
private struct Dimmer: Shape {
    let hole: CGRect?
    func path(in rect: CGRect) -> Path {
        var path = Path(rect)
        if let hole { path.addRoundedRect(in: hole, cornerSize: CGSize(width: 14, height: 14), style: .continuous) }
        return path
    }
}
