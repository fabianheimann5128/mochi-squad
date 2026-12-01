import AppKit
import SwiftUI

/// Design tokens (dark theme, modelled on Rakazo's packages/ui-tokens, see NOTICE).
enum Desk {
    static func rgb(_ red: Double, _ green: Double, _ blue: Double) -> Color {
        Color(.sRGB, red: red / 255, green: green / 255, blue: blue / 255)
    }
    static let canvas = rgb(10, 10, 10)          // --background
    static let card = rgb(35, 35, 35)            // --card, --muted
    static let incoming = card                   // reply bubble
    static let bubble = rgb(38, 96, 235)         // own messages: strong blue, at least 4.5:1 with the text
    static let pillSelected = rgb(62, 62, 62)    // selected pill in pickers
    static let relayed = rgb(28, 40, 72)         // relayed message
    static let dialog = rgb(22, 22, 22)          // --dialog
    static let glass = rgb(44, 44, 46)           // --glass-fill
    static let glassStroke = Color(white: 0.99).opacity(0.15)
    static let selected = rgb(29, 29, 29)        // --sidebar-accent
    static let hover = rgb(33, 33, 33)           // --accent
    static let text = Color(white: 0.96)         // --foreground
    static let dim = Color(white: 0.96).opacity(0.66)
    static let faint = Color(white: 0.96).opacity(0.54)
    static let rule = Color(white: 0.96).opacity(0.06)
    static let edge = Color(white: 0.96).opacity(0.10)
    static let primary = rgb(245, 245, 245)      // --primary
    static let onPrimary = rgb(18, 18, 18)
    static let accent = rgb(77, 155, 255)        // --link, --unread
    static let success = rgb(0, 186, 105)
    static let working = rgb(14, 159, 90)
    static let warning = rgb(226, 134, 0)
    static let danger = rgb(255, 100, 99)
    /// Writing on the red: dark, as white on it stays below 3:1 (WCAG 2.2 asks 4.5:1 for text).
    static let onDanger = rgb(18, 18, 18)

    static func railWidth(_ width: CGFloat) -> CGFloat { min(340, max(250, width * 0.22)).rounded() }
    static func panelWidth(_ width: CGFloat) -> CGFloat { min(420, max(300, width * 0.25)).rounded() }
}

/// Button as a pill. `primary` is white like Rakazo's main buttons.
struct PillButtonStyle: ButtonStyle {
    var primary = false
    /// For what cannot be undone: red.
    var danger = false
    func makeBody(configuration: Configuration) -> some View {
        let strong = primary || danger
        return configuration.label.font(.system(size: 13, weight: strong ? .semibold : .medium)).lineLimit(1).fixedSize()
            .foregroundStyle(danger ? Desk.onDanger : (primary ? Desk.onPrimary : Desk.text))
            .padding(.horizontal, 13).frame(minHeight: 30)
            .background(danger ? Desk.danger : (primary ? Desk.primary : Desk.hover), in: Capsule())
            .overlay { if !strong { Capsule().strokeBorder(Desk.edge) } }
            .opacity(configuration.isPressed ? 0.85 : 1)
            .contentShape(Capsule())
            .pressFeel(configuration.isPressed)
    }
}

extension ButtonStyle where Self == PillButtonStyle {
    static var pill: PillButtonStyle { PillButtonStyle() }
    static var primaryPill: PillButtonStyle { PillButtonStyle(primary: true) }
    static var dangerPill: PillButtonStyle { PillButtonStyle(danger: true) }
}

/// A button that looks as plain as `.plain` but answers the press: it gives a little and springs back,
/// with a faint tap on a Force Touch trackpad. Every plain button in the app uses it.
struct PressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.9 : 1)
            .pressFeel(configuration.isPressed)
    }
}

extension ButtonStyle where Self == PressButtonStyle {
    static var press: PressButtonStyle { PressButtonStyle() }
}

private struct PressFeel: ViewModifier {
    let pressed: Bool
    @Environment(\.accessibilityReduceMotion) private var still

    func body(content: Content) -> some View {
        content
            .scaleEffect(pressed && !still ? 0.96 : 1)
            .animation(still ? nil : .spring(response: 0.22, dampingFraction: 0.6), value: pressed)
            .onChange(of: pressed) { _, down in
                // Only where a Force Touch trackpad can feel it; elsewhere macOS ignores it.
                if down { NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now) }
            }
    }
}

extension View {
    /// Explanatory text: dim, a little air between the lines, short enough lines to read comfortably.
    func explanation(_ size: CGFloat = 12.5) -> some View {
        font(.system(size: size)).foregroundStyle(Desk.dim).lineSpacing(3)
            .fixedSize(horizontal: false, vertical: true).frame(maxWidth: 560, alignment: .leading)
    }

    /// The press of a button: a small give and a spring back.
    func pressFeel(_ pressed: Bool) -> some View { modifier(PressFeel(pressed: pressed)) }
}

/// Picker made of grey pills inside a capsule.
struct PillPicker<Value: Hashable>: View {
    @Binding var selection: Value
    let options: [(Value, String)]
    var body: some View {
        HStack(spacing: 2) {
            ForEach(Array(options.enumerated()), id: \.offset) { _, option in
                let chosen = option.0 == selection
                Button { selection = option.0 } label: {
                    Text(option.1).font(.system(size: 12.5, weight: chosen ? .semibold : .regular))
                        .foregroundStyle(chosen ? Desk.text : Desk.dim)
                        .padding(.horizontal, 11).frame(height: 26)
                        .background { if chosen { Capsule().fill(Desk.pillSelected) } }
                        .contentShape(Capsule())
                }.buttonStyle(.press).accessibilityAddTraits(chosen ? .isSelected : [])
            }
        }.padding(3).background(Desk.card, in: Capsule()).overlay { Capsule().strokeBorder(Desk.edge) }.fixedSize()
    }
}

/// Round button on the left of the composer.
struct RoundGlyph: View {
    let name: String
    var body: some View {
        Image(systemName: name).font(.system(size: 14, weight: .medium)).foregroundStyle(Desk.dim)
            .frame(width: 32, height: 32).background(Desk.card, in: Circle())
            .overlay { Circle().strokeBorder(Desk.edge) }.contentShape(Circle())
    }
}

/// Send button on the right of the composer.
struct SendGlyph: View {
    @Environment(\.isEnabled) private var enabled
    var body: some View {
        Image(systemName: "arrow.up").font(.system(size: 14, weight: .semibold))
            .foregroundStyle(enabled ? Desk.onPrimary : Desk.text.opacity(0.3)).frame(width: 32, height: 32)
            .background(enabled ? Desk.primary : Desk.primary.opacity(0.13), in: Circle()).contentShape(Circle())
            // Lights up with a small pop as soon as there is something to send.
            .scaleEffect(enabled ? 1 : 0.92)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: enabled)
    }
}

/// Centred grey line, e.g. "Today 9:40" or a notice in the team chat.
struct NoticeLine: View {
    let text: String
    var body: some View {
        Text(text).font(.system(size: 14)).foregroundStyle(Desk.dim).multilineTextAlignment(.center)
            .padding(.horizontal, 14).padding(.vertical, 4).frame(maxWidth: .infinity)
    }
}

/// "is typing …" as three travelling dots in a reply bubble.
struct TypingBubble: View {
    let name: String
    @Environment(\.accessibilityReduceMotion) private var still
    var body: some View {
        // The dots hop one after another in a soft wave.
        TimelineView(.animation(minimumInterval: 1 / 30, paused: still)) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            HStack(spacing: 5) {
                ForEach(0..<3, id: \.self) { index in
                    let wave = still ? 0 : max(0, sin((time * 2 * .pi / 1.1) - Double(index) * 0.9))
                    Circle().fill(Color(white: 0.45 + 0.4 * wave)).frame(width: 6, height: 6).offset(y: -3 * wave)
                }
            }.padding(.horizontal, 16).padding(.vertical, 13)
                .background(Desk.incoming, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }.accessibilityLabel(t(name + " is typing", name + " schreibt"))
    }
}

/// Floating pill with a glass look (title in the chat header).
struct GlassPill<Content: View>: View {
    @ViewBuilder let content: () -> Content
    var body: some View {
        HStack(spacing: 8, content: content)
            .padding(.leading, 4).padding(.trailing, 14).padding(.vertical, 4).frame(minHeight: 38)
            .background(Desk.glass, in: Capsule()).overlay { Capsule().strokeBorder(Desk.glassStroke) }
            .shadow(color: .black.opacity(0.25), radius: 6, y: 2)
    }
}

extension View {
    /// Composer as a capsule: send on the right, a round button on the left.
    func composerCapsule() -> some View {
        padding(.leading, 12).padding(.trailing, 10).padding(.vertical, 10).frame(minHeight: 52)
            .background(Desk.card, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(Desk.edge).allowsHitTesting(false) }
    }

    /// Input field or card with a border.
    func field(_ radius: CGFloat = 10, fill: Color = Desk.card) -> some View {
        background(fill, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Desk.edge).allowsHitTesting(false) }
    }

    /// Dialog surface: --dialog, pill buttons, dark scheme.
    func dialogStyle() -> some View {
        buttonStyle(.pill).tint(Desk.accent).preferredColorScheme(.dark).foregroundStyle(Desk.text).background(Desk.dialog)
    }
}

/// A compact menu in the shape of a pill: the current choice with a small chevron; the options open on click.
struct PillMenu: View {
    let title: String
    let options: [(value: String, label: String)]
    let current: String
    let pick: (String) -> Void

    var body: some View {
        Menu {
            ForEach(options, id: \.value) { option in
                Button { pick(option.value) } label: {
                    if option.value == current { Label(option.label, systemImage: "checkmark") } else { Text(option.label) }
                }
            }
        } label: {
            HStack(spacing: 6) {
                Text(title).font(.system(size: 13, weight: .medium)).lineLimit(1)
                Image(systemName: "chevron.up.chevron.down").font(.system(size: 9, weight: .semibold)).foregroundStyle(Desk.dim)
            }
            .foregroundStyle(Desk.text).padding(.horizontal, 12).frame(height: 32)
            .background(Desk.card, in: Capsule()).overlay { Capsule().strokeBorder(Desk.edge) }.contentShape(Capsule())
        }.menuStyle(.button).buttonStyle(.press).menuIndicator(.hidden).fixedSize()
    }
}

/// Ring chart: segments in order, clockwise from the top, with small gaps; the centre shows `label`.
struct Donut<Label: View>: View {
    let parts: [(color: Color, value: Double)]
    var lineWidth: CGFloat = 12
    @ViewBuilder let label: () -> Label

    var body: some View {
        let total = max(parts.reduce(0) { $0 + $1.value }, 0.0001)
        let gap = parts.count > 1 ? 0.006 : 0
        ZStack {
            Circle().stroke(Color.white.opacity(0.06), lineWidth: lineWidth)
            ForEach(Array(parts.enumerated()), id: \.offset) { index, part in
                let start = parts.prefix(index).reduce(0) { $0 + $1.value } / total
                let end = start + part.value / total
                Circle().trim(from: start + gap, to: max(start + gap, end - gap))
                    .stroke(part.color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt))
                    .rotationEffect(.degrees(-90))
            }
            label()
        }
        .padding(lineWidth / 2)
        .animation(.easeOut(duration: 0.4), value: parts.map(\.value))
    }
}

/// A soft entrance: the view fades in and rises a few points, optionally a little after its neighbours.
/// Plays once when the view first appears; with "Reduce motion" it simply is there.
private struct Rise: ViewModifier {
    let delay: Double
    let distance: CGFloat
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var still

    func body(content: Content) -> some View {
        content
            .opacity(shown || still ? 1 : 0)
            .offset(y: shown || still ? 0 : distance)
            .onAppear {
                guard !shown, !still else { return }
                withAnimation(.spring(response: 0.5, dampingFraction: 0.86).delay(delay)) { shown = true }
            }
    }
}

/// Lifts a card a little while the pointer rests on it: a shadow only, so the hover area never moves under the pointer.
private struct HoverLift: ViewModifier {
    @State private var hovered = false

    func body(content: Content) -> some View {
        content
            .shadow(color: .black.opacity(hovered ? 0.3 : 0), radius: hovered ? 14 : 0, y: hovered ? 8 : 0)
            .animation(.easeOut(duration: 0.18), value: hovered)
            .onHover { hovered = $0 }
    }
}

/// A message that just arrived springs in from below; one that was already there (or scrolls back into view) is
/// simply there. `born` is when the app first saw it; anything older than a moment never animates.
private struct Arrive: ViewModifier {
    @State private var shown: Bool
    @Environment(\.accessibilityReduceMotion) private var still

    init(born: Date?) {
        _shown = State(initialValue: born.map { Date().timeIntervalSince($0) > 1.2 } ?? true)
    }

    func body(content: Content) -> some View {
        content
            .opacity(shown || still ? 1 : 0)
            .offset(y: shown || still ? 0 : 14)
            .scaleEffect(shown || still ? 1 : 0.97, anchor: .bottom)
            .onAppear {
                guard !shown else { return }
                withAnimation(.spring(response: 0.42, dampingFraction: 0.78)) { shown = true }
            }
    }
}

extension View {
    func arrive(born: Date?) -> some View { modifier(Arrive(born: born)) }
    func rise(_ delay: Double = 0, distance: CGFloat = 12) -> some View { modifier(Rise(delay: delay, distance: distance)) }
    func hoverLift() -> some View { modifier(HoverLift()) }
}

/// Thin, quiet scroll bars everywhere in the window: the overlay style (only while scrolling), the small size and a
/// light knob on the dark surface. SwiftUI has no switch for this, so the window's scroll views are adjusted directly.
struct ThinScrollers: NSViewRepresentable {
    final class Probe: NSView {
        private var timer: Timer?
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            timer?.invalidate()
            guard window != nil else { return }
            tune()
            // Chats, sheets' parents and lists appear later: look again now and then (cheap, only flags are set).
            timer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in self?.tune() }
        }
        override func removeFromSuperview() { timer?.invalidate(); super.removeFromSuperview() }
        private func tune() {
            guard let root = window?.contentView else { return }
            var stack = [root]
            while let view = stack.popLast() {
                if let scroll = view as? NSScrollView { Self.thin(scroll) }
                stack += view.subviews
            }
        }
        static func thin(_ scroll: NSScrollView) {
            if scroll.scrollerStyle != .overlay { scroll.scrollerStyle = .overlay }
            if scroll.scrollerKnobStyle != .light { scroll.scrollerKnobStyle = .light }
            for scroller in [scroll.verticalScroller, scroll.horizontalScroller].compactMap({ $0 }) where scroller.controlSize != .small {
                scroller.controlSize = .small
            }
        }
    }
    func makeNSView(context: Context) -> Probe { Probe() }
    func updateNSView(_ view: Probe, context: Context) {}
}
