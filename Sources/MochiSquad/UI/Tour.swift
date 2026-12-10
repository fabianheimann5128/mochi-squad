import SwiftUI

/// The guided tour after setup: one part of the window after the other is lit, with a short note beside it,
/// "Next" and "Skip tour". It ends where the work begins: Mochi asks what the user is working on.
enum TourStep: Int, CaseIterable, Hashable {
    // Five steps (01.12.2026: "viel zu viel Zeug"): running tasks, the plan's gauge and help explain themselves.
    case coordinator, skills, tools, settings, start

    /// `name` is what the user called the coordinator.
    func title(_ name: String = "Mochi") -> String {
        switch self {
        case .coordinator: return t("This is \(name)", "Das ist \(name)")
        // The step lights the store button, so it says the store's name (the case keeps its old name for saved tours).
        case .skills: return Store.name
        case .tools: return t("Tools", "Werkzeuge")
        case .settings: return t("Settings", "Einstellungen")
        case .start: return t("Let's get to know each other", "Lernen wir uns kennen")
        }
    }

    func text(_ name: String = "Mochi") -> String {
        switch self {
        case .coordinator:
            return t("Tell \(name) what you need. \(name) does it, and gets helpers for the bigger things by itself.",
                     "Sag \(name) einfach, was du brauchst. \(name) erledigt es und holt sich für Größeres selbst Helfer.")
        case .skills:
            return t("Apps like Job applications, Finance and Shopping, one click each. Every app teaches \(name) a new kind of work.",
                     "Apps wie Bewerbungen, Finanzen und Shopping, mit einem Klick. Jede App bringt \(name) eine neue Art von Arbeit bei.")
        case .tools:
            return t("Memory, calendar, e-mail, and a look at \(name)'s helpers: for when you want more.",
                     "Gedächtnis, Kalender, E-Mail und ein Blick auf die Helfer von \(name): für später, wenn du mehr willst.")
        case .settings:
            return t("Your iPhone, messengers, more plans and this tour, any time.",
                     "Dein iPhone, Messenger, weitere Abos und diese Tour, jederzeit.")
        case .start:
            return t("\(name) asks who you are and what you are working on, and remembers it from now on.",
                     "\(name) fragt, wer du bist und woran du arbeitest, und merkt es sich von jetzt an.")
        }
    }

    /// How long a starting tour waits for the coordinator to come into sight before it shows its card anyway.
    static let anchorWait = 1.5

    /// May the card show? Once the tour is under way, always (later steps glide or sit in the middle). At its start
    /// only once no page covers the window and the part it points at is in sight, or after `anchorWait` (`shown`).
    func canShow(shown: Bool, anchored: Bool, pageOpen: Bool) -> Bool {
        shown || self == .start || (anchored && !pageOpen)
    }

    /// Shown once per Mac user after setup; Settings can start it again.
    static let doneKey = "tourDone"
    /// Mochi's first greeting, sent once ever: a tour seen again ends without a second one. "Pending" while the
    /// coordinator was not there yet at the end of the tour.
    static let welcomeKey = "welcomeSent"
    static let welcomePendingKey = "welcomePending"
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

/// Dims the window, cuts out the current part and puts the note beside it. The light glides from part to part;
/// the first and the last step are a card in the middle. Without a part to point at the note sits in the middle too.
struct TourOverlay: View {
    let step: TourStep
    let anchors: [TourStep: Anchor<CGRect>]
    let next: () -> Void
    let skip: () -> Void
    @Environment(\.accessibilityReduceMotion) private var still
    @EnvironmentObject private var settings: SettingsStore
    @State private var glow = false
    /// The coordinator by the name the user gave it.
    private var coordinatorName: String { settings.value.coordinatorName }

    private let bubbleWidth: CGFloat = 320
    private var centered: Bool { step == .start }

    var body: some View {
        GeometryReader { proxy in
            let spot = centered ? nil : anchors[step].map { proxy[$0].insetBy(dx: -7, dy: -7) }
            let place = placement(near: spot, in: proxy.size)
            ZStack(alignment: .topLeading) {
                // The window darkened with a hole where the lit part is. Clicks outside the note do nothing:
                // the tour is left only with its own buttons.
                // Frosted and darkened: on the app's dark ground a plain shade would hardly show.
                let hole = Dimmer(hole: spot ?? CGRect(x: proxy.size.width / 2, y: proxy.size.height / 2, width: 0, height: 0))
                ZStack {
                    Rectangle().fill(.ultraThinMaterial).opacity(0.85)
                    Rectangle().fill(Color.black.opacity(0.18))
                }
                .mask { hole.fill(style: FillStyle(eoFill: true)) }
                .contentShape(Rectangle())
                .onTapGesture {}
                if let spot {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Desk.accent.opacity(glow ? 0.95 : 0.55), lineWidth: 2)
                        .shadow(color: Desk.accent.opacity(glow ? 0.7 : 0.3), radius: glow ? 14 : 6)
                        .frame(width: spot.width, height: spot.height).position(x: spot.midX, y: spot.midY)
                        .allowsHitTesting(false)
                }
                card(pointing: place.edge, tipY: spot.map { $0.midY - place.point.y } ?? 0)
                    .frame(width: centered ? 380 : bubbleWidth)
                    .position(place.point)
                    .id(step)
                    .transition(.asymmetric(insertion: .opacity.combined(with: .scale(scale: 0.96)), removal: .opacity))
            }
            .animation(still ? nil : .spring(response: 0.45, dampingFraction: 0.85), value: step)
        }
        .ignoresSafeArea()
        .transition(.opacity)
        .onAppear {
            guard !still else { return }
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) { glow = true }
        }
    }

    private var symbol: String? {
        switch step {
        case .coordinator, .start: return nil
        case .skills: return "storefront"
        case .tools: return "square.grid.2x2"
        case .settings: return "gearshape"
        }
    }

    /// The note: an icon or Mochi, title, text, progress and buttons. A small tip points at the lit part.
    private func card(pointing edge: Edge?, tipY: CGFloat) -> some View {
        VStack(alignment: centered ? .center : .leading, spacing: 12) {
            HStack(alignment: .top) {
                if let symbol {
                    Image(systemName: symbol).font(.system(size: 16, weight: .semibold)).foregroundStyle(Desk.accent)
                        .frame(width: 38, height: 38).background(Desk.accent.opacity(0.16), in: Circle())
                } else {
                    MochiAvatar(key: MochiLook.coordinator.key, size: centered ? 76 : 46, working: !still, round: true)
                }
                if !centered {
                    Spacer(minLength: 0)
                    progress.padding(.top, 6)
                }
            }
            VStack(alignment: centered ? .center : .leading, spacing: 6) {
                Text(step.title(coordinatorName)).font(.system(size: centered ? 19 : 15.5, weight: .semibold)).foregroundStyle(Desk.text)
                    .multilineTextAlignment(centered ? .center : .leading).fixedSize(horizontal: false, vertical: true)
                Text(step.text(coordinatorName)).font(.system(size: 13.5)).foregroundStyle(Desk.dim).lineSpacing(2.5)
                    .multilineTextAlignment(centered ? .center : .leading).fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 12) {
                if !centered {
                    Button(t("Skip tour", "Tour überspringen"), action: skip).buttonStyle(.press)
                        .font(.system(size: 12.5, weight: .medium)).foregroundStyle(Desk.faint)
                        .lineLimit(1).fixedSize()
                    Spacer(minLength: 0)
                }
                Button(action: next) {
                    HStack(spacing: 6) {
                        Text(centered ? t("Let's go", "Los geht's") : t("Next", "Weiter"))
                        Image(systemName: "arrow.right").font(.system(size: 11, weight: .bold))
                    }
                    .font(.system(size: 13, weight: .semibold)).foregroundStyle(Desk.onAccentFill).lineLimit(1).fixedSize()
                    .padding(.horizontal, centered ? 22 : 16).padding(.vertical, centered ? 10 : 8)
                    // The darker blue: white on Desk.accent reaches only 2.8:1, on this one 5.3:1 (WCAG AA asks 4.5:1).
                    .background(Desk.accentFill, in: Capsule())
                    .shadow(color: Desk.accentFill.opacity(0.45), radius: 10, y: 3)
                }
                .buttonStyle(.press).keyboardShortcut(.defaultAction)
                .accessibilityIdentifier("tour-next")
            }
            .padding(.top, 4)
        }
        .padding(centered ? 28 : 18)
        .frame(maxWidth: .infinity, alignment: centered ? .center : .leading)
        .background {
            RoundedRectangle(cornerRadius: 20, style: .continuous).fill(.ultraThinMaterial)
                .overlay { RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Desk.card.opacity(0.82)) }
        }
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(LinearGradient(colors: [Desk.accent.opacity(0.45), Desk.edge], startPoint: .topLeading, endPoint: .bottomTrailing))
        }
        .overlay(alignment: edge == .leading ? .leading : .trailing) {
            if let edge {
                Tip().fill(Desk.card).frame(width: 9, height: 18)
                    .rotationEffect(edge == .leading ? .zero : .degrees(180))
                    // Level with the lit part, also when the note had to move to stay inside the window.
                    .offset(x: edge == .leading ? -8 : 8, y: max(-60, min(60, tipY)))
            }
        }
        .shadow(color: .black.opacity(0.45), radius: 26, y: 10)
    }

    /// One dot per step, the current one long and blue.
    private var progress: some View {
        HStack(spacing: 4) {
            ForEach(TourStep.allCases.filter { $0 != .start }, id: \.self) { item in
                Capsule().fill(item == step ? Desk.accent : item.rawValue < step.rawValue ? Desk.dim : Desk.faint.opacity(0.5))
                    .frame(width: item == step ? 14 : 5, height: 5)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(t("Step \(step.rawValue + 1) of \(TourStep.allCases.count - 1)", "Schritt \(step.rawValue + 1) von \(TourStep.allCases.count - 1)"))
    }

    /// Right of the lit part when there is room, otherwise left of it; level with it, kept inside the window.
    /// The edge says on which side of the note its tip sits.
    private func placement(near spot: CGRect?, in size: CGSize) -> (point: CGPoint, edge: Edge?) {
        guard let spot else { return (CGPoint(x: size.width / 2, y: size.height / 2), nil) }
        let half = bubbleWidth / 2, margin: CGFloat = 18, estimatedHeight: CGFloat = 190
        let right = spot.maxX + margin + half
        let fitsRight = right + half + margin <= size.width
        let x = fitsRight ? right : max(half + margin, spot.minX - margin - half)
        let y = min(max(spot.midY, estimatedHeight / 2 + margin), size.height - estimatedHeight / 2 - margin)
        return (CGPoint(x: x, y: y), fitsRight ? .leading : .trailing)
    }
}

/// The small triangle on the note's side, pointing left.
private struct Tip: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

/// The whole window with a rounded hole that glides from part to part: filled even-odd, the hole stays clear.
private struct Dimmer: Shape {
    var hole: CGRect

    var animatableData: AnimatablePair<AnimatablePair<CGFloat, CGFloat>, AnimatablePair<CGFloat, CGFloat>> {
        get { AnimatablePair(AnimatablePair(hole.origin.x, hole.origin.y), AnimatablePair(hole.width, hole.height)) }
        set { hole = CGRect(x: newValue.first.first, y: newValue.first.second, width: newValue.second.first, height: newValue.second.second) }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path(rect)
        if hole.width > 0, hole.height > 0 {
            path.addRoundedRect(in: hole, cornerSize: CGSize(width: 14, height: 14), style: .continuous)
        }
        return path
    }
}
