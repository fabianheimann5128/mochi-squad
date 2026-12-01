import SwiftUI

// Mochi avatars: Mochi Squad's own character. A softly melting mochi on a dark tile,
// plus builds, head pieces, eyes and extras from a construction kit.

/// Look of a mochi. Stored as the key "mochi:<build>.<top>.<eyes>.<extra>:<RRGGBB>".
struct MochiLook: Equatable, Hashable {
    // New parts are only ever appended: the raw values are stored in every agent's key.
    enum Build: Int, CaseIterable { case classic, tall, chubby, small, slim, flat, mini }
    enum Top: Int, CaseIterable {
        case none, bear, cat, bunny, antenna, horns, tuft, sprout
        case headphones, cap, beanie, crown, propeller, flower, spikes
        case wizard, topHat, halo, unicorn, chef, headband, party, leaf
    }
    enum Eyes: Int, CaseIterable { case oval, happy, wink, big, sleepy, shiny, focused, star, heart, dot, squint, anime, lashes, button }
    enum Extra: Int, CaseIterable { case none, glasses, blush, bow, scarf, freckles, moustache, badge, sunglasses, bowtie, monocle, tongue, bandaid, pearls, sweat, whiskers }

    var build = Build.classic
    var top = Top.none
    var eyes = Eyes.oval
    var extra = Extra.none
    var hex = "F7F2EA"

    static var palette: [(name: String, hex: String)] { [
        (t("Cream", "Creme"), "F7F2EA"), (t("Blue", "Blau"), "4C8DFF"), (t("Green", "Grün"), "3CCB7F"), (t("Coral", "Koralle"), "FF6B5E"), (t("Sun", "Sonne"), "FFC43D"),
        (t("Violet", "Violett"), "9B7BFF"), (t("Teal", "Türkis"), "2CC5B6"), (t("Pink", "Rosa"), "FF7EB6"), (t("Slate", "Schiefer"), "94A3B8"),
        (t("Mint", "Mint"), "8EE3C8"), (t("Lavender", "Lavendel"), "C7B8FF"), (t("Peach", "Pfirsich"), "FFB38A"), (t("Sky", "Himmel"), "7FD3FF"),
        (t("Lime", "Limette"), "B5E356"), (t("Cherry", "Kirsche"), "E0405A"), (t("Navy", "Marine"), "3B4BA8"), (t("Gold", "Gold"), "E8B14A"),
        (t("Charcoal", "Anthrazit"), "4A4F5A")
    ] }
    /// The mochi of the coordinator and the app: cream-coloured with cat ears.
    static let coordinator = MochiLook(top: .cat)

    var key: String { "mochi:\(build.rawValue).\(top.rawValue).\(eyes.rawValue).\(extra.rawValue):\(hex)" }

    init(build: Build = .classic, top: Top = .none, eyes: Eyes = .oval, extra: Extra = .none, hex: String = "F7F2EA") {
        self.build = build; self.top = top; self.eyes = eyes; self.extra = extra; self.hex = hex
    }

    /// Reads a stored key. Anything else (including old keys) yields a fixed look derived from the text.
    init(key: String) {
        let parts = key.split(separator: ":")
        if parts.count == 3, parts[0] == "mochi" {
            let v = parts[1].split(separator: ".").compactMap { Int($0) }
            if v.count == 4, let b = Build(rawValue: v[0]), let t = Top(rawValue: v[1]), let e = Eyes(rawValue: v[2]),
               let x = Extra(rawValue: v[3]), parts[2].count == 6, UInt32(parts[2], radix: 16) != nil {
                self.init(build: b, top: t, eyes: e, extra: x, hex: String(parts[2]).uppercased())
                return
            }
        }
        var generator = SeededGenerator(seed: Self.stableHash(key))
        self = Self.legacy(using: &generator)
    }

    /// The look derived from a text that is no stored key. It draws from the kit as it was before the studio grew
    /// (4 shapes, 15 head pieces, 8 eyes, 8 extras, 9 colours), so such a key keeps the face it always had; parts
    /// added later are only appended and never change it.
    static func legacy<G: RandomNumberGenerator>(using generator: inout G) -> MochiLook {
        MochiLook(build: Build.allCases.prefix(4).randomElement(using: &generator)!,
                  top: Top.allCases.prefix(15).randomElement(using: &generator)!,
                  eyes: Eyes.allCases.prefix(8).randomElement(using: &generator)!,
                  extra: Extra.allCases.prefix(8).randomElement(using: &generator)!,
                  hex: palette.prefix(9).dropFirst().randomElement(using: &generator)!.hex)
    }

    /// Random but balanced look for a new agent.
    static func random<G: RandomNumberGenerator>(using generator: inout G) -> MochiLook {
        MochiLook(build: Build.allCases.randomElement(using: &generator)!,
                  top: Top.allCases.randomElement(using: &generator)!,
                  eyes: Eyes.allCases.randomElement(using: &generator)!,
                  extra: Extra.allCases.randomElement(using: &generator)!,
                  hex: palette.dropFirst().randomElement(using: &generator)!.hex)
    }
    static func random() -> MochiLook {
        var generator = SystemRandomNumberGenerator()
        return random(using: &generator)
    }

    /// FNV-1a: stable across program launches (unlike `hashValue`).
    static func stableHash(_ text: String) -> UInt64 {
        text.utf8.reduce(14_695_981_039_346_656_037) { ($0 ^ UInt64($1)) &* 1_099_511_628_211 }
    }

    var color: Color { Mochi.color(hex) }
}

/// Deterministic randomness (SplitMix64) for fixed looks derived from a text.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// Drawing shapes and colours of the mochis (coordinates 0 … 100: crown at y = 4, eyes at 40, foot at `foot`).
enum Mochi {
    static let foot: CGFloat = 69
    /// Round head that softly melts into a wide foot at the bottom.
    static let body: Path = {
        var p = Path()
        p.move(to: CGPoint(x: 50, y: 4))
        p.addCurve(to: CGPoint(x: 83.1, y: 37.1), control1: CGPoint(x: 69.4, y: 4), control2: CGPoint(x: 83.1, y: 17.7))
        p.addCurve(to: CGPoint(x: 99, y: 62.1), control1: CGPoint(x: 83.1, y: 50.7), control2: CGPoint(x: 96.7, y: 53))
        p.addCurve(to: CGPoint(x: 91, y: foot), control1: CGPoint(x: 100.2, y: 66.7), control2: CGPoint(x: 96.7, y: foot))
        p.addLine(to: CGPoint(x: 9, y: foot))
        p.addCurve(to: CGPoint(x: 1, y: 62.1), control1: CGPoint(x: 3.3, y: foot), control2: CGPoint(x: -0.2, y: 66.7))
        p.addCurve(to: CGPoint(x: 16.9, y: 37.1), control1: CGPoint(x: 3.3, y: 53), control2: CGPoint(x: 16.9, y: 50.7))
        p.addCurve(to: CGPoint(x: 50, y: 4), control1: CGPoint(x: 16.9, y: 17.7), control2: CGPoint(x: 30.6, y: 4))
        p.closeSubpath()
        return p
    }()

    static let eyeInk = Color(.sRGB, red: 16 / 255, green: 16 / 255, blue: 20 / 255)

    static func rgb(_ hex: String) -> (Double, Double, Double) {
        let v = UInt32(hex, radix: 16) ?? 0xFFFFFF
        return (Double(v >> 16 & 0xFF), Double(v >> 8 & 0xFF), Double(v & 0xFF))
    }
    static func color(_ hex: String, factor: Double = 1) -> Color {
        let (r, g, b) = rgb(hex)
        return Color(.sRGB, red: min(255, r * factor) / 255, green: min(255, g * factor) / 255, blue: min(255, b * factor) / 255)
    }
    /// Dark eyes as long as they stand out enough from the body (WCAG contrast ≥ 3.5).
    static func darkEyes(_ hex: String) -> Bool {
        func channel(_ c: Double) -> Double { let s = c / 255; return s <= 0.03928 ? s / 12.92 : pow((s + 0.055) / 1.055, 2.4) }
        let (r, g, b) = rgb(hex)
        let body = 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b)
        let ink = 0.2126 * channel(16) + 0.7152 * channel(16) + 0.0722 * channel(20)
        return (max(body, ink) + 0.05) / (min(body, ink) + 0.05) >= 3.5
    }

    /// Head pieces that merge with the body and get the same lighting (body coordinates).
    static func topShape(_ top: MochiLook.Top) -> Path {
        var p = Path()
        switch top {
        case .none, .sprout, .headphones, .cap, .beanie, .crown, .propeller, .flower,
             .wizard, .topHat, .halo, .unicorn, .chef, .headband, .party, .leaf: break
        case .bear:
            p.addEllipse(in: CGRect(x: 22, y: 6, width: 19, height: 19))
            p.addEllipse(in: CGRect(x: 59, y: 6, width: 19, height: 19))
        case .cat:
            // Pointed ears: steep on the outside, flatter on the inside, with a slightly rounded tip.
            for side in [-1.0, 1.0] {
                func at(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: 50 + side * x, y: y) }
                p.move(to: at(31, 32))
                p.addLine(to: at(29, 1))
                p.addQuadCurve(to: at(25, -2), control: at(28, -3))
                p.addLine(to: at(9, 14))
                p.closeSubpath()
            }
        case .bunny:
            p.addRoundedRect(in: CGRect(x: 30, y: -20, width: 12, height: 36), cornerSize: CGSize(width: 6, height: 6))
            p.addRoundedRect(in: CGRect(x: 58, y: -20, width: 12, height: 36), cornerSize: CGSize(width: 6, height: 6))
        case .antenna:
            p.addRoundedRect(in: CGRect(x: 48.8, y: -6, width: 2.4, height: 14), cornerSize: CGSize(width: 1.2, height: 1.2))
            p.addEllipse(in: CGRect(x: 45, y: -13, width: 10, height: 10))
        case .horns:
            for (base, tip) in [(CGPoint(x: 33, y: 13), CGPoint(x: 28, y: -2)), (CGPoint(x: 67, y: 13), CGPoint(x: 72, y: -2))] {
                p.move(to: CGPoint(x: base.x - 6, y: base.y))
                p.addQuadCurve(to: tip, control: CGPoint(x: base.x - 5, y: base.y - 9))
                p.addQuadCurve(to: CGPoint(x: base.x + 6, y: base.y), control: CGPoint(x: tip.x + (base.x > 50 ? -2 : 2), y: base.y - 3))
                p.closeSubpath()
            }
        case .tuft:
            for (x, y, r) in [(42.0, 6.0, 6.0), (50.0, 1.5, 7.0), (58.0, 6.0, 6.0)] {
                p.addEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
            }
        case .spikes:
            for (x, tipX, tipY) in [(36.0, 31.0, -3.0), (45.0, 44.0, -8.0), (55.0, 57.0, -7.0), (64.0, 70.0, -1.0)] {
                p.move(to: CGPoint(x: x - 6, y: 14))
                p.addLine(to: CGPoint(x: tipX, y: tipY))
                p.addLine(to: CGPoint(x: x + 6, y: 14))
                p.closeSubpath()
            }
        }
        return p
    }

    /// Body and head piece as one area (true union, independent of the parts' winding direction).
    static func silhouette(_ top: MochiLook.Top) -> Path {
        let extra = topShape(top)
        return extra.isEmpty ? body : body.union(extra)
    }

    /// Headwear that follows the head contour exactly: the body above `cut`, slightly enlarged as if put on.
    static func headCover(cut: CGFloat, grow: CGFloat = 1.06) -> Path {
        let top = body.intersection(Path(CGRect(x: -30, y: -30, width: 160, height: 30 + cut)))
        return top.applying(CGAffineTransform(translationX: 50, y: cut).scaledBy(x: grow, y: grow).translatedBy(x: -50, y: -cut))
    }

    static func buildScale(_ build: MochiLook.Build) -> (x: Double, y: Double) {
        switch build {
        case .classic: return (1, 1)
        case .tall: return (0.86, 1.06)
        case .chubby: return (1.06, 0.9)
        case .small: return (0.9, 0.82)
        case .slim: return (0.76, 1.1)
        case .flat: return (1.18, 0.78)
        case .mini: return (0.74, 0.68)
        }
    }
}

private extension GraphicsContext {
    /// Elliptical radial gradient, clipped to `clip` (like an SVG radialGradient with gradientTransform).
    func ellipseFill(_ clip: Path, center: CGPoint, rx: CGFloat, ry: CGFloat, radius: CGFloat = 1, stops: [Gradient.Stop]) {
        var c = self
        c.clip(to: clip)
        c.translateBy(x: center.x, y: center.y)
        c.scaleBy(x: rx, y: ry)
        c.fill(Path(CGRect(x: -3, y: -3, width: 6, height: 6)),
               with: .radialGradient(Gradient(stops: stops), center: .zero, startRadius: 0, endRadius: radius))
    }
    /// Radial gradient in the shape's dimensions (objectBoundingBox): cx, cy, r as fractions.
    func boxFill(_ shape: Path, cx: CGFloat, cy: CGFloat, r: CGFloat, stops: [Gradient.Stop]) {
        let box = shape.boundingRect
        ellipseFill(shape, center: CGPoint(x: box.minX + cx * box.width, y: box.minY + cy * box.height),
                    rx: r * box.width, ry: r * box.height, stops: stops)
    }
}

/// Avatar of an agent. Drawn statically; only those currently working breathe and blink (saves CPU time).
struct MochiAvatar: View {
    let key: String
    let size: CGFloat
    var working = false
    /// Round instead of a tile, for pills and chips.
    var round = false
    @Environment(\.accessibilityReduceMotion) private var still
    /// The window is in the background (another app in front, the screen locked): the Mochi holds still then.
    #if os(macOS)
    @Environment(\.controlActiveState) private var active
    private var inactive: Bool { active == .inactive }
    #else
    @Environment(\.scenePhase) private var phase
    private var inactive: Bool { phase != .active }
    #endif

    var body: some View {
        let look = MochiLook(key: key)
        Group {
            if working && !still {
                TimelineView(.animation(minimumInterval: 1 / 20, paused: inactive)) { moment in
                    let t = moment.date.timeIntervalSinceReferenceDate
                    let phase = t.truncatingRemainder(dividingBy: 3.6)
                    MochiCanvas(look: look, breathe: (1 - cos(t * 2 * .pi / 2.2)) / 2, blink: phase < 0.16 ? sin(phase / 0.16 * .pi) : 0, round: round)
                }
            } else {
                MochiCanvas(look: look, round: round)
            }
        }.frame(width: size, height: size).accessibilityHidden(true)
    }
}

/// A mochi character on its tile.
struct MochiCanvas: View, Equatable {
    let look: MochiLook
    var breathe: Double = 0
    var blink: Double = 0
    /// Draw without the tile, e.g. for the app icon with its own background.
    var showsPlate = true
    var round = false

    var body: some View {
        Canvas { ctx, canvas in
            let s = min(canvas.width, canvas.height) / 100
            ctx.scaleBy(x: s, y: s)
            let plate = round ? Path(ellipseIn: CGRect(x: 0, y: 0, width: 100, height: 100))
                : Path(roundedRect: CGRect(x: 0, y: 0, width: 100, height: 100), cornerRadius: 23, style: .continuous)
            ctx.clip(to: plate)
            if showsPlate {
                ctx.fill(plate, with: .color(Color(.sRGB, red: 20 / 255, green: 20 / 255, blue: 20 / 255)))
                ctx.fill(plate, with: .radialGradient(Gradient(colors: [look.color.opacity(0.16), .clear]), center: CGPoint(x: 50, y: 40), startRadius: 0, endRadius: 70))
            }
            draw(&ctx)
            if showsPlate {
                let border = round ? Path(ellipseIn: CGRect(x: 0.5, y: 0.5, width: 99, height: 99))
                    : Path(roundedRect: CGRect(x: 0.5, y: 0.5, width: 99, height: 99), cornerRadius: 22.5, style: .continuous)
                ctx.stroke(border, with: .color(Color.white.opacity(0.1)), lineWidth: 1)
            }
        }
    }

    private func draw(_ ctx: inout GraphicsContext) {
        let hex = look.hex
        let base = Mochi.color(hex)
        var body = ctx
        // The foot sits flush with the bottom edge of the tile and extends slightly past it at the sides; build and breathing scale around the foot.
        let build = Mochi.buildScale(look.build), size = 1.15
        body.translateBy(x: 50, y: 103)
        body.scaleBy(x: size * build.x * (1 - 0.015 * breathe), y: size * build.y * (1 + 0.035 * breathe))
        body.translateBy(x: -50, y: -Mochi.foot)
        let shape = Mochi.silhouette(look.top)

        // Base tone with light from the top left, dark flank at the bottom right, gloss spot and bright edge.
        body.boxFill(shape, cx: 0.4, cy: 0.3, r: 0.8, stops: [.init(color: Mochi.color(hex, factor: 1.08), location: 0), .init(color: base, location: 0.45),
                                                              .init(color: Mochi.color(hex, factor: 0.78), location: 1)])
        body.drawLayer { layer in
            layer.clip(to: shape)
            layer.drawLayer { shade in
                shade.addFilter(.blur(radius: 8))
                shade.fill(Path(ellipseIn: CGRect(x: 59, y: 35, width: 60, height: 50)), with: .color(Mochi.color(hex, factor: 0.45).opacity(0.75)))
                shade.fill(Path(ellipseIn: CGRect(x: -2, y: 66, width: 104, height: 20)), with: .color(Mochi.color(hex, factor: 0.4).opacity(0.8)))
            }
            layer.drawLayer { gloss in
                gloss.addFilter(.blur(radius: 5.5))
                gloss.fill(Path(ellipseIn: CGRect(x: 17, y: 10, width: 32, height: 18)), with: .color(.white.opacity(0.5)))
            }
            layer.drawLayer { edge in
                edge.addFilter(.blur(radius: 0.9))
                edge.stroke(shape.applying(CGAffineTransform(translationX: 0.9, y: 1.6)), with: .color(.white.opacity(0.35)), lineWidth: 1.8)
            }
        }
        drawHeadwear(&body)
        let dark = Mochi.darkEyes(hex)
        let ink = dark ? Mochi.eyeInk : Color(white: 0.96)
        drawBlush(&body, strength: look.extra == .blush ? 0.9 : 0.5)
        if look.extra != .moustache {
            var mouth = Path()
            mouth.move(to: CGPoint(x: 46, y: 50.5))
            mouth.addQuadCurve(to: CGPoint(x: 54, y: 50.5), control: CGPoint(x: 50, y: 55.5))
            body.stroke(mouth, with: .color(ink), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
        }
        if look.extra == .freckles { drawFreckles(&body, ink: ink) }
        if look.extra == .scarf { drawScarf(&body) }
        if look.extra == .badge { drawBadge(&body) }
        drawEyes(&body, ink: ink, glint: dark ? Color(white: 0.96) : Mochi.eyeInk)
        if look.extra == .glasses { drawGlasses(&body, ink: ink) }
        if look.extra == .bow { drawBow(&body) }
        if look.extra == .moustache { drawMoustache(&body, ink: ink) }
        switch look.extra {
        case .sunglasses: drawSunglasses(&body)
        case .bowtie: drawBowtie(&body)
        case .monocle: drawMonocle(&body)
        case .tongue: body.fill(Path(ellipseIn: CGRect(x: 47.6, y: 51.6, width: 4.8, height: 5.2)), with: .color(Color(.sRGB, red: 1, green: 0.45, blue: 0.52)))
        case .bandaid: drawBandaid(&body)
        case .pearls: drawPearls(&body)
        case .sweat: drawSweat(&body)
        case .whiskers: drawWhiskers(&body, ink: ink)
        default: break
        }
    }

    private func drawEyes(_ ctx: inout GraphicsContext, ink: Color, glint: Color) {
        for (index, x) in [40.5, 59.5].enumerated() {
            var eye = ctx
            eye.translateBy(x: x, y: 40)
            let style = look.eyes == .wink && index == 1 ? MochiLook.Eyes.happy : look.eyes
            switch style {
            case .shiny:
                let w: CGFloat = 11, h: CGFloat = 14.5
                eye.scaleBy(x: 1, y: max(0.08, 1 - blink))
                eye.fill(Path(roundedRect: CGRect(x: -w / 2, y: -h / 2, width: w, height: h), cornerRadius: w / 2),
                         with: .linearGradient(Gradient(colors: [ink.opacity(0.82), ink]), startPoint: CGPoint(x: 0, y: -h / 2), endPoint: CGPoint(x: 0, y: h / 2)))
                if blink < 0.5 {
                    eye.fill(Path(ellipseIn: CGRect(x: -3.4, y: -5.2, width: 4.6, height: 4.6)), with: .color(glint.opacity(0.95)))
                    eye.fill(Path(ellipseIn: CGRect(x: 0.8, y: 1.8, width: 2.2, height: 2.2)), with: .color(glint.opacity(0.6)))
                }
            case .focused:
                eye.scaleBy(x: 1, y: max(0.08, 1 - blink))
                eye.fill(Path(roundedRect: CGRect(x: -5, y: -4.2, width: 10, height: 10.5), cornerRadius: 5), with: .color(ink))
                if blink < 0.5 { eye.fill(Path(ellipseIn: CGRect(x: -2.8, y: -2.6, width: 3, height: 3)), with: .color(glint.opacity(0.85))) }
                var brow = Path()
                let side: CGFloat = index == 0 ? 1 : -1
                brow.move(to: CGPoint(x: -side * 6.5, y: -10.5))
                brow.addLine(to: CGPoint(x: side * 5.5, y: -6.5))
                ctx.stroke(brow.applying(CGAffineTransform(translationX: x, y: 40)), with: .color(ink.opacity(0.9)),
                           style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
            case .star:
                var star = Path()
                for i in 0..<10 {
                    let radius: CGFloat = i % 2 == 0 ? 7.6 : 3.2
                    let angle = CGFloat(i) * .pi / 5 - .pi / 2
                    let point = CGPoint(x: cos(angle) * radius, y: sin(angle) * radius)
                    if i == 0 { star.move(to: point) } else { star.addLine(to: point) }
                }
                star.closeSubpath()
                eye.fill(star, with: .color(ink))
                eye.fill(Path(ellipseIn: CGRect(x: -2.4, y: -3, width: 2.4, height: 2.4)), with: .color(glint.opacity(0.8)))
            case .heart:
                var heart = Path()
                heart.move(to: CGPoint(x: 0, y: 6))
                heart.addCurve(to: CGPoint(x: -6.6, y: -2.2), control1: CGPoint(x: -3, y: 3.5), control2: CGPoint(x: -6.6, y: 1.2))
                heart.addCurve(to: CGPoint(x: 0, y: -3.6), control1: CGPoint(x: -6.6, y: -7.2), control2: CGPoint(x: -1.2, y: -7.4))
                heart.addCurve(to: CGPoint(x: 6.6, y: -2.2), control1: CGPoint(x: 1.2, y: -7.4), control2: CGPoint(x: 6.6, y: -7.2))
                heart.addCurve(to: CGPoint(x: 0, y: 6), control1: CGPoint(x: 6.6, y: 1.2), control2: CGPoint(x: 3, y: 3.5))
                heart.closeSubpath()
                eye.scaleBy(x: 1, y: max(0.08, 1 - blink))
                eye.fill(heart, with: .linearGradient(Gradient(colors: [Color(.sRGB, red: 1, green: 0.42, blue: 0.52), Color(.sRGB, red: 0.88, green: 0.16, blue: 0.3)]),
                                                      startPoint: CGPoint(x: 0, y: -6), endPoint: CGPoint(x: 0, y: 6)))
                eye.fill(Path(ellipseIn: CGRect(x: -4.2, y: -4.4, width: 2.6, height: 2.6)), with: .color(.white.opacity(0.85)))
            case .dot:
                eye.scaleBy(x: 1, y: max(0.08, 1 - blink))
                eye.fill(Path(ellipseIn: CGRect(x: -3.3, y: -2.6, width: 6.6, height: 6.6)), with: .color(ink))
            case .squint:
                var mark = Path()
                let side: CGFloat = index == 0 ? 1 : -1
                mark.move(to: CGPoint(x: -side * 4.5, y: -4.5))
                mark.addLine(to: CGPoint(x: side * 4, y: 0))
                mark.addLine(to: CGPoint(x: -side * 4.5, y: 4.5))
                eye.stroke(mark, with: .color(ink), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
            case .anime:
                let w: CGFloat = 13, h: CGFloat = 18
                eye.scaleBy(x: 1, y: max(0.08, 1 - blink))
                let outer = Path(ellipseIn: CGRect(x: -w / 2, y: -h / 2, width: w, height: h))
                eye.fill(outer, with: .color(ink))
                var iris = eye
                iris.clip(to: outer)
                iris.fill(Path(ellipseIn: CGRect(x: -w / 2 + 1.4, y: -1, width: w - 2.8, height: h / 2 + 2)),
                          with: .linearGradient(Gradient(colors: [Mochi.color("2CC5B6", factor: 0.6), Mochi.color("7FD3FF")]),
                                                startPoint: CGPoint(x: 0, y: 0), endPoint: CGPoint(x: 0, y: h / 2)))
                if blink < 0.5 {
                    eye.fill(Path(ellipseIn: CGRect(x: -4.4, y: -6.6, width: 5.2, height: 5.6)), with: .color(.white.opacity(0.95)))
                    eye.fill(Path(ellipseIn: CGRect(x: 1.4, y: 2.6, width: 2.4, height: 2.4)), with: .color(.white.opacity(0.8)))
                }
            case .lashes:
                let w: CGFloat = 10.4, h: CGFloat = 15
                eye.scaleBy(x: 1, y: max(0.08, 1 - blink))
                eye.fill(Path(ellipseIn: CGRect(x: -w / 2, y: -h / 2, width: w, height: h)), with: .color(ink))
                if blink < 0.5 { eye.fill(Path(ellipseIn: CGRect(x: -3.2, y: -4.6, width: 3.2, height: 4)), with: .color(glint.opacity(0.7))) }
                let side: CGFloat = index == 0 ? -1 : 1
                var lashes = Path()
                for (fromX, fromY, toX, toY) in [(3.6, -5.6, 7.6, -8.4), (4.8, -3.4, 8.8, -4.6), (5.2, -1.0, 8.8, -0.8)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] {
                    lashes.move(to: CGPoint(x: side * fromX, y: fromY)); lashes.addLine(to: CGPoint(x: side * toX, y: toY))
                }
                eye.stroke(lashes, with: .color(ink), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
            case .button:
                eye.scaleBy(x: 1, y: max(0.08, 1 - blink))
                eye.fill(Path(ellipseIn: CGRect(x: -6.2, y: -6.2, width: 12.4, height: 12.4)), with: .color(ink))
                if blink < 0.5 {
                    eye.fill(Path(ellipseIn: CGRect(x: -3.8, y: -4.2, width: 4.4, height: 4.4)), with: .color(glint.opacity(0.9)))
                    eye.fill(Path(ellipseIn: CGRect(x: 1.4, y: 1.4, width: 1.8, height: 1.8)), with: .color(glint.opacity(0.6)))
                }
            case .oval, .wink, .big:
                let big = style == .big
                let w: CGFloat = big ? 12.5 : 10.4, h: CGFloat = big ? 17 : 16
                eye.scaleBy(x: 1, y: max(0.08, 1 - blink))
                eye.fill(Path(ellipseIn: CGRect(x: -w / 2, y: -h / 2, width: w, height: h)),
                         with: .linearGradient(Gradient(stops: [.init(color: ink.opacity(0.8), location: 0), .init(color: ink, location: 0.35),
                                                                .init(color: ink, location: 1)]),
                                               startPoint: CGPoint(x: -w / 2, y: -h / 2), endPoint: CGPoint(x: w * 0.3, y: h / 2)))
                if blink < 0.5 {
                    let r: CGFloat = big ? 2.6 : 1.4
                    eye.fill(Path(ellipseIn: CGRect(x: -1.6 - r, y: -3.8 - r * 1.5, width: 2 * r, height: 3 * r)),
                             with: .color(glint.opacity(big ? 0.75 : 0.15)))
                }
            case .happy:
                var arc = Path()
                arc.move(to: CGPoint(x: -5, y: 2))
                arc.addQuadCurve(to: CGPoint(x: 5, y: 2), control: CGPoint(x: 0, y: -7))
                eye.stroke(arc, with: .color(ink), style: StrokeStyle(lineWidth: 3.2, lineCap: .round))
            case .sleepy:
                var lid = Path()
                lid.move(to: CGPoint(x: -5, y: 0))
                lid.addQuadCurve(to: CGPoint(x: 5, y: 0), control: CGPoint(x: 0, y: 4.5))
                eye.stroke(lid, with: .color(ink), style: StrokeStyle(lineWidth: 3, lineCap: .round))
            }
        }
    }

    private func drawBlush(_ ctx: inout GraphicsContext, strength: Double) {
        for x in [28.0, 72.0] {
            ctx.fill(Path(ellipseIn: CGRect(x: x - 7, y: 46, width: 14, height: 9)),
                     with: .radialGradient(Gradient(colors: [Color(.sRGB, red: 1, green: 0.45, blue: 0.55, opacity: strength), .clear]),
                                           center: CGPoint(x: x, y: 50.5), startRadius: 0, endRadius: 7))
        }
    }

    private func drawGlasses(_ ctx: inout GraphicsContext, ink: Color) {
        var frame = Path()
        frame.addEllipse(in: CGRect(x: 31.5, y: 31, width: 18, height: 18))
        frame.addEllipse(in: CGRect(x: 50.5, y: 31, width: 18, height: 18))
        frame.move(to: CGPoint(x: 47.5, y: 38))
        frame.addQuadCurve(to: CGPoint(x: 52.5, y: 38), control: CGPoint(x: 50, y: 35.5))
        ctx.fill(Path(ellipseIn: CGRect(x: 31.5, y: 31, width: 18, height: 18)), with: .color(.white.opacity(0.08)))
        ctx.fill(Path(ellipseIn: CGRect(x: 50.5, y: 31, width: 18, height: 18)), with: .color(.white.opacity(0.08)))
        ctx.stroke(frame, with: .color(ink.opacity(0.9)), lineWidth: 2)
    }

    private func drawBow(_ ctx: inout GraphicsContext) {
        let ribbon = Mochi.color(look.hex == "FF6B5E" || look.hex == "FF7EB6" ? "F7F2EA" : "FF6B5E")
        var bow = Path()
        bow.move(to: CGPoint(x: 66, y: 16))
        bow.addQuadCurve(to: CGPoint(x: 56, y: 9), control: CGPoint(x: 58, y: 18))
        bow.addQuadCurve(to: CGPoint(x: 66, y: 16), control: CGPoint(x: 57, y: 3))
        bow.move(to: CGPoint(x: 66, y: 16))
        bow.addQuadCurve(to: CGPoint(x: 77, y: 12), control: CGPoint(x: 76, y: 20))
        bow.addQuadCurve(to: CGPoint(x: 66, y: 16), control: CGPoint(x: 74, y: 5))
        ctx.fill(bow, with: .linearGradient(Gradient(colors: [ribbon, ribbon.opacity(0.8)]),
                                            startPoint: CGPoint(x: 56, y: 6), endPoint: CGPoint(x: 77, y: 20)))
        ctx.fill(Path(ellipseIn: CGRect(x: 63.5, y: 13.5, width: 5, height: 5)), with: .color(ribbon))
    }

    /// Contrast colour for accessories so they stand out from any body colour.
    private var accentHex: String {
        switch look.hex {
        case "FF6B5E", "FF7EB6": return "4C8DFF"
        case "FFC43D": return "2CC5B6"
        default: return "FF6B5E"
        }
    }
    private var accent: Color { Mochi.color(accentHex) }
    /// Darker, opaque shade of the accessory colour (for shadows and visors).
    private var accentShade: Color { Mochi.color(accentHex, factor: 0.72) }

    /// Sculpted, shaded surface with light from the top right, matching the body.
    private func solid(_ ctx: GraphicsContext, _ shape: Path, hex: String) {
        ctx.boxFill(shape, cx: 0.62, cy: 0.2, r: 1.0, stops: [
            .init(color: Mochi.color(hex, factor: 1.14), location: 0), .init(color: Mochi.color(hex), location: 0.4),
            .init(color: Mochi.color(hex, factor: 0.66), location: 1)])
        ctx.boxFill(shape, cx: 0.66, cy: 0.16, r: 0.34, stops: [
            .init(color: .white.opacity(0.32), location: 0), .init(color: .white.opacity(0), location: 1)])
    }
    /// Soft shadow cast by an accessory onto the body, below `y`.
    private func castShadow(_ ctx: GraphicsContext, below y: CGFloat, depth: CGFloat = 7) {
        var clipped = ctx
        clipped.clip(to: Mochi.body)
        clipped.fill(Path(CGRect(x: 0, y: y, width: 100, height: depth)),
                     with: .linearGradient(Gradient(colors: [.black.opacity(0.26), .black.opacity(0)]),
                                           startPoint: CGPoint(x: 50, y: y), endPoint: CGPoint(x: 50, y: y + depth)))
    }
    private static let charcoalHex = "2C2F36"
    private static let creamHex = "F3F0EA"

    /// Tall hats sit a little lower, so they stay inside the tile; the face is drawn on the untouched context.
    private func drawHeadwear(_ ctx: inout GraphicsContext) {
        var hat = ctx
        if [.wizard, .party, .chef].contains(look.top) { hat.translateBy(x: 0, y: 5) }
        drawHat(&hat)
    }

    private func drawHat(_ ctx: inout GraphicsContext) {
        switch look.top {
        case .sprout: drawSprout(&ctx)
        case .headphones:
            // Headband follows the head contour with a small gap; ear cups sit at eye level on the edge.
            let outline = Mochi.body.applying(CGAffineTransform(translationX: 50, y: 40).scaledBy(x: 1.075, y: 1.075).translatedBy(x: -50, y: -40))
            var band = ctx
            band.clip(to: Path(CGRect(x: -30, y: -30, width: 160, height: 64)))
            band.stroke(outline, with: .color(Mochi.color(Self.charcoalHex)), style: StrokeStyle(lineWidth: 4.4, lineCap: .round))
            band.stroke(outline.applying(CGAffineTransform(translationX: 0.6, y: -0.9)), with: .color(.white.opacity(0.22)), lineWidth: 1)
            for x in [12.5, 87.5] {
                let cup = Path(roundedRect: CGRect(x: x - 6.5, y: 29, width: 13, height: 22), cornerRadius: 6.5, style: .continuous)
                solid(ctx, cup, hex: Self.charcoalHex)
                solid(ctx, Path(roundedRect: CGRect(x: x - 2.6, y: 33.5, width: 5.2, height: 13), cornerRadius: 2.6), hex: accentHex)
            }
        case .cap:
            let cap = Mochi.headCover(cut: 17)
            let box = cap.boundingRect
            castShadow(ctx, below: 17)
            // Visor points to the front right and lies beneath the cap.
            var visor = Path()
            visor.move(to: CGPoint(x: 52, y: 14))
            visor.addCurve(to: CGPoint(x: box.maxX + 17, y: 19.5), control1: CGPoint(x: 68, y: 12.5), control2: CGPoint(x: box.maxX + 12, y: 14.5))
            visor.addCurve(to: CGPoint(x: 52, y: 20), control1: CGPoint(x: box.maxX + 8, y: 23), control2: CGPoint(x: 66, y: 21))
            visor.closeSubpath()
            solid(ctx, visor, hex: accentHex)
            ctx.fill(visor, with: .color(.black.opacity(0.22)))
            solid(ctx, cap, hex: accentHex)
            solid(ctx, Path(ellipseIn: CGRect(x: 47.6, y: box.minY - 1.4, width: 4.8, height: 3.4)), hex: accentHex)
            var seam = Path()
            seam.move(to: CGPoint(x: 50, y: box.minY + 2)); seam.addQuadCurve(to: CGPoint(x: 62, y: 16.5), control: CGPoint(x: 60, y: box.minY + 3))
            ctx.stroke(seam, with: .color(.black.opacity(0.14)), lineWidth: 0.7)
        case .beanie:
            let hat = Mochi.headCover(cut: 18, grow: 1.08)
            let box = hat.boundingRect
            castShadow(ctx, below: 21)
            solid(ctx, hat, hex: accentHex)
            // Knit ribs
            var ribs = ctx
            ribs.clip(to: hat)
            for x in stride(from: box.minX + 5, to: box.maxX, by: 6.5) {
                var rib = Path(); rib.move(to: CGPoint(x: x, y: 20)); rib.addQuadCurve(to: CGPoint(x: 50 + (x - 50) * 0.35, y: box.minY), control: CGPoint(x: x, y: 6))
                ribs.stroke(rib, with: .color(.black.opacity(0.12)), lineWidth: 0.8)
            }
            solid(ctx, Path(roundedRect: CGRect(x: box.minX - 1.8, y: 13.5, width: box.width + 3.6, height: 8.5), cornerRadius: 4.2, style: .continuous), hex: Self.creamHex)
            solid(ctx, Path(ellipseIn: CGRect(x: 43.2, y: box.minY - 10.5, width: 13.6, height: 13.6)), hex: Self.creamHex)
        case .crown:
            let base = Mochi.headCover(cut: 13, grow: 1.05).intersection(Path(CGRect(x: 0, y: 6.5, width: 100, height: 7)))
            let box = base.boundingRect
            castShadow(ctx, below: 13, depth: 5)
            var points = Path()
            let left = box.minX + 1.5, right = box.maxX - 1.5, y = box.minY + 1
            points.move(to: CGPoint(x: left, y: y + 2))
            for (fx, py) in [(0.0, -11.0), (0.25, -3.5), (0.5, -15.0), (0.75, -3.5), (1.0, -11.0)] {
                points.addLine(to: CGPoint(x: left + (right - left) * fx + (fx == 0 ? -2.5 : fx == 1 ? 2.5 : 0), y: y + py))
            }
            points.addLine(to: CGPoint(x: right, y: y + 2))
            points.closeSubpath()
            solid(ctx, points, hex: "FFC53D")
            solid(ctx, base, hex: "F0A91E")
            for (fx, hex) in [(0.2, "2A92FE"), (0.5, "FF3E51"), (0.8, "2A92FE")] {
                solid(ctx, Path(ellipseIn: CGRect(x: left + (right - left) * fx - 1.9, y: box.midY - 1.9, width: 3.8, height: 3.8)), hex: hex)
            }
            for (fx, py) in [(0.0, -11.0), (0.5, -15.0), (1.0, -11.0)] {
                let cx = left + (right - left) * fx + (fx == 0 ? -2.5 : fx == 1 ? 2.5 : 0)
                solid(ctx, Path(ellipseIn: CGRect(x: cx - 1.8, y: y + py - 2.6, width: 3.6, height: 3.6)), hex: "FFD86B")
            }
        case .propeller:
            let cap = Mochi.headCover(cut: 16, grow: 1.07)
            let box = cap.boundingRect
            castShadow(ctx, below: 17, depth: 5)
            solid(ctx, cap, hex: accentHex)
            solid(ctx, Path(roundedRect: CGRect(x: box.minX - 1.2, y: 13, width: box.width + 2.4, height: 4.6), cornerRadius: 2.3), hex: Self.creamHex)
            solid(ctx, Path(roundedRect: CGRect(x: 48.8, y: box.minY - 8, width: 2.4, height: 9), cornerRadius: 1.2), hex: Self.charcoalHex)
            let hub = CGPoint(x: 50, y: box.minY - 8.5)
            for (dx, hex) in [(-10.0, "FFAF38"), (10.0, "2A92FE")] {
                solid(ctx, Path(ellipseIn: CGRect(x: hub.x + dx - 9.5, y: hub.y - 3.2, width: 19, height: 6.4)), hex: hex)
            }
            solid(ctx, Path(ellipseIn: CGRect(x: hub.x - 2.8, y: hub.y - 2.8, width: 5.6, height: 5.6)), hex: Self.creamHex)
        case .flower:
            let center = CGPoint(x: 66, y: 14)
            ctx.drawLayer { layer in
                layer.addFilter(.shadow(color: .black.opacity(0.3), radius: 1.6, x: 0, y: 1.2))
                for i in 0..<5 {
                    let angle = CGFloat(i) * 2 * .pi / 5 - .pi / 2
                    layer.fill(Path(ellipseIn: CGRect(x: center.x + cos(angle) * 5.2 - 4.3, y: center.y + sin(angle) * 5.2 - 4.3, width: 8.6, height: 8.6)),
                               with: .color(Mochi.color(Self.creamHex)))
                }
            }
            solid(ctx, Path(ellipseIn: CGRect(x: center.x - 3.4, y: center.y - 3.4, width: 6.8, height: 6.8)), hex: "FFAF38")
        case .wizard:
            castShadow(ctx, below: 13, depth: 5)
            var cone = Path()
            cone.move(to: CGPoint(x: 29, y: 12))
            cone.addCurve(to: CGPoint(x: 62, y: -22), control1: CGPoint(x: 40, y: 4), control2: CGPoint(x: 50, y: -10))
            cone.addQuadCurve(to: CGPoint(x: 66, y: -17), control: CGPoint(x: 67, y: -22))
            cone.addCurve(to: CGPoint(x: 71, y: 12), control1: CGPoint(x: 62, y: -6), control2: CGPoint(x: 66, y: 4))
            cone.closeSubpath()
            solid(ctx, cone, hex: "5B4BCC")
            solid(ctx, Path(ellipseIn: CGRect(x: 19, y: 8.5, width: 62, height: 8)), hex: "4A3BB0")
            for (x, y, r) in [(45.0, -2.0, 2.0), (55.0, 5.0, 1.4), (58.0, -10.0, 1.2)] {
                solid(ctx, Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)), hex: "FFD86B")
            }
        case .topHat:
            castShadow(ctx, below: 12, depth: 5)
            solid(ctx, Path(roundedRect: CGRect(x: 36, y: -15, width: 28, height: 26), cornerRadius: 2.5, style: .continuous), hex: Self.charcoalHex)
            solid(ctx, Path(roundedRect: CGRect(x: 36, y: 2.5, width: 28, height: 5), cornerRadius: 1), hex: accentHex)
            solid(ctx, Path(ellipseIn: CGRect(x: 25, y: 8.5, width: 50, height: 7)), hex: Self.charcoalHex)
        case .halo:
            ctx.drawLayer { glow in
                glow.addFilter(.blur(radius: 2.2))
                glow.stroke(Path(ellipseIn: CGRect(x: 31, y: -12, width: 38, height: 9)), with: .color(Color(.sRGB, red: 1, green: 0.85, blue: 0.4, opacity: 0.8)), lineWidth: 4)
            }
            ctx.stroke(Path(ellipseIn: CGRect(x: 31, y: -12, width: 38, height: 9)), with: .color(Mochi.color("FFD86B")), lineWidth: 2.6)
        case .unicorn:
            var horn = Path()
            horn.move(to: CGPoint(x: 43.5, y: 9))
            horn.addLine(to: CGPoint(x: 50, y: -21))
            horn.addLine(to: CGPoint(x: 56.5, y: 9))
            horn.closeSubpath()
            solid(ctx, horn, hex: "FFD86B")
            var twist = ctx
            twist.clip(to: horn)
            for y in stride(from: -16.0, to: 9.0, by: 5.5) {
                var line = Path(); line.move(to: CGPoint(x: 40, y: y + 4)); line.addLine(to: CGPoint(x: 60, y: y - 1))
                twist.stroke(line, with: .color(Mochi.color("E8A63A")), lineWidth: 1.3)
            }
        case .chef:
            castShadow(ctx, below: 12, depth: 5)
            for (x, y, r) in [(38.0, -4.0, 9.5), (62.0, -4.0, 9.5), (50.0, -10.0, 11.5)] {
                solid(ctx, Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)), hex: "FAFAF7")
            }
            solid(ctx, Path(roundedRect: CGRect(x: 32, y: -1, width: 36, height: 13), cornerRadius: 3, style: .continuous), hex: "FAFAF7")
            var pleats = ctx
            pleats.clip(to: Path(roundedRect: CGRect(x: 32, y: -1, width: 36, height: 13), cornerRadius: 3))
            for x in stride(from: 38.0, to: 68.0, by: 6) {
                var line = Path(); line.move(to: CGPoint(x: x, y: -1)); line.addLine(to: CGPoint(x: x, y: 12))
                pleats.stroke(line, with: .color(.black.opacity(0.08)), lineWidth: 0.8)
            }
        case .headband:
            var clipped = ctx
            clipped.clip(to: Mochi.body)
            var band = Path()
            band.move(to: CGPoint(x: 10, y: 24)); band.addQuadCurve(to: CGPoint(x: 90, y: 24), control: CGPoint(x: 50, y: 16))
            clipped.stroke(band, with: .color(accent), style: StrokeStyle(lineWidth: 6, lineCap: .round))
            clipped.stroke(band.applying(CGAffineTransform(translationX: 0, y: -1.6)), with: .color(.white.opacity(0.2)), lineWidth: 1)
            for (dx, dy) in [(9.0, -6.0), (11.0, 3.0)] {
                var tail = Path()
                tail.move(to: CGPoint(x: 80, y: 22)); tail.addQuadCurve(to: CGPoint(x: 80 + dx, y: 22 + dy), control: CGPoint(x: 86, y: 22 + dy / 2 - 3))
                ctx.stroke(tail, with: .color(accentShade), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            }
        case .party:
            castShadow(ctx, below: 11, depth: 4)
            var cone = Path()
            cone.move(to: CGPoint(x: 40, y: 10)); cone.addLine(to: CGPoint(x: 57, y: -19)); cone.addLine(to: CGPoint(x: 64, y: 8)); cone.closeSubpath()
            solid(ctx, cone, hex: accentHex)
            var stripes = ctx
            stripes.clip(to: cone)
            for y in stride(from: -14.0, to: 12.0, by: 7) {
                var stripe = Path(); stripe.move(to: CGPoint(x: 36, y: y + 6)); stripe.addLine(to: CGPoint(x: 68, y: y - 2))
                stripes.stroke(stripe, with: .color(Mochi.color(Self.creamHex).opacity(0.85)), lineWidth: 2.4)
            }
            solid(ctx, Path(ellipseIn: CGRect(x: 53.5, y: -23.5, width: 7.5, height: 7.5)), hex: "FFD86B")
        case .leaf:
            var stem = Path()
            stem.move(to: CGPoint(x: 50, y: 6)); stem.addQuadCurve(to: CGPoint(x: 53, y: -4), control: CGPoint(x: 50, y: 0))
            ctx.stroke(stem, with: .color(Color(.sRGB, red: 0.35, green: 0.5, blue: 0.2)), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            var blade = Path()
            blade.move(to: CGPoint(x: 53, y: -4))
            blade.addQuadCurve(to: CGPoint(x: 72, y: -12), control: CGPoint(x: 58, y: -16))
            blade.addQuadCurve(to: CGPoint(x: 53, y: -4), control: CGPoint(x: 68, y: -2))
            ctx.fill(blade, with: .linearGradient(Gradient(colors: [Color(.sRGB, red: 0.45, green: 0.82, blue: 0.35), Color(.sRGB, red: 0.2, green: 0.58, blue: 0.25)]),
                                                  startPoint: CGPoint(x: 53, y: -4), endPoint: CGPoint(x: 72, y: -12)))
            var vein = Path(); vein.move(to: CGPoint(x: 54, y: -5)); vein.addQuadCurve(to: CGPoint(x: 70, y: -11.5), control: CGPoint(x: 62, y: -10))
            ctx.stroke(vein, with: .color(.white.opacity(0.3)), lineWidth: 0.7)
        default: break
        }
    }

    private func drawSunglasses(_ ctx: inout GraphicsContext) {
        let lens = Gradient(colors: [Color(white: 0.22), Color(white: 0.05)])
        for x in [30.5, 50.5] {
            let shape = Path(roundedRect: CGRect(x: x, y: 33, width: 19, height: 13.5), cornerRadius: 5, style: .continuous)
            ctx.fill(shape, with: .linearGradient(lens, startPoint: CGPoint(x: x, y: 33), endPoint: CGPoint(x: x, y: 46.5)))
            var shine = Path(); shine.move(to: CGPoint(x: x + 4, y: 43)); shine.addLine(to: CGPoint(x: x + 10, y: 35.5))
            ctx.stroke(shine, with: .color(.white.opacity(0.35)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
        }
        var bridge = Path(); bridge.move(to: CGPoint(x: 49, y: 37)); bridge.addLine(to: CGPoint(x: 51.5, y: 37))
        ctx.stroke(bridge, with: .color(Color(white: 0.1)), lineWidth: 2.2)
    }

    private func drawBowtie(_ ctx: inout GraphicsContext) {
        var tie = Path()
        tie.move(to: CGPoint(x: 50, y: 61)); tie.addLine(to: CGPoint(x: 40, y: 55.5)); tie.addLine(to: CGPoint(x: 40, y: 66.5)); tie.closeSubpath()
        tie.move(to: CGPoint(x: 50, y: 61)); tie.addLine(to: CGPoint(x: 60, y: 55.5)); tie.addLine(to: CGPoint(x: 60, y: 66.5)); tie.closeSubpath()
        solid(ctx, tie, hex: accentHex)
        solid(ctx, Path(roundedRect: CGRect(x: 47.3, y: 58, width: 5.4, height: 6), cornerRadius: 1.6), hex: accentHex)
        ctx.fill(Path(roundedRect: CGRect(x: 47.3, y: 58, width: 5.4, height: 6), cornerRadius: 1.6), with: .color(.black.opacity(0.18)))
    }

    private func drawMonocle(_ ctx: inout GraphicsContext) {
        let gold = Mochi.color("E8B14A")
        ctx.fill(Path(ellipseIn: CGRect(x: 50.5, y: 31, width: 18, height: 18)), with: .color(.white.opacity(0.1)))
        ctx.stroke(Path(ellipseIn: CGRect(x: 50.5, y: 31, width: 18, height: 18)), with: .color(gold), lineWidth: 2)
        var chain = Path(); chain.move(to: CGPoint(x: 68, y: 44)); chain.addQuadCurve(to: CGPoint(x: 74, y: 64), control: CGPoint(x: 76, y: 52))
        ctx.stroke(chain, with: .color(gold.opacity(0.85)), style: StrokeStyle(lineWidth: 1, dash: [1.6, 1.2]))
    }

    private func drawBandaid(_ ctx: inout GraphicsContext) {
        var plaster = ctx
        plaster.translateBy(x: 27, y: 50)
        plaster.rotate(by: .degrees(-24))
        let strip = Path(roundedRect: CGRect(x: -8, y: -2.8, width: 16, height: 5.6), cornerRadius: 2.8)
        plaster.fill(strip, with: .color(Color(.sRGB, red: 0.96, green: 0.8, blue: 0.62)))
        plaster.fill(Path(roundedRect: CGRect(x: -3, y: -2.8, width: 6, height: 5.6), cornerRadius: 1), with: .color(Color(.sRGB, red: 0.9, green: 0.7, blue: 0.52)))
        for dx in [-5.5, 5.5] { plaster.fill(Path(ellipseIn: CGRect(x: dx - 0.6, y: -0.6, width: 1.2, height: 1.2)), with: .color(.black.opacity(0.18))) }
    }

    private func drawPearls(_ ctx: inout GraphicsContext) {
        for i in 0..<9 {
            let f = CGFloat(i) / 8
            let x = 24 + f * 52, y = 57 + sin(f * .pi) * 5
            solid(ctx, Path(ellipseIn: CGRect(x: x - 2.4, y: y - 2.4, width: 4.8, height: 4.8)), hex: "F6F1E8")
        }
    }

    private func drawSweat(_ ctx: inout GraphicsContext) {
        var drop = Path()
        drop.move(to: CGPoint(x: 74, y: 18))
        drop.addQuadCurve(to: CGPoint(x: 77.5, y: 27), control: CGPoint(x: 79, y: 23))
        drop.addQuadCurve(to: CGPoint(x: 70.5, y: 27), control: CGPoint(x: 74, y: 31))
        drop.addQuadCurve(to: CGPoint(x: 74, y: 18), control: CGPoint(x: 69, y: 23))
        ctx.fill(drop, with: .linearGradient(Gradient(colors: [Color(.sRGB, red: 0.75, green: 0.92, blue: 1), Color(.sRGB, red: 0.35, green: 0.68, blue: 1)]),
                                             startPoint: CGPoint(x: 74, y: 18), endPoint: CGPoint(x: 74, y: 29)))
        ctx.fill(Path(ellipseIn: CGRect(x: 72, y: 23, width: 1.8, height: 2.6)), with: .color(.white.opacity(0.8)))
    }

    private func drawWhiskers(_ ctx: inout GraphicsContext, ink: Color) {
        var lines = Path()
        for side in [-1.0, 1.0] {
            for (dy, ty) in [(-1.5, -4.0), (1.0, 1.0), (3.5, 6.0)] {
                lines.move(to: CGPoint(x: 50 + side * 15, y: 49 + dy))
                lines.addLine(to: CGPoint(x: 50 + side * 29, y: 49 + ty))
            }
        }
        ctx.stroke(lines, with: .color(ink.opacity(0.7)), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
    }

    /// Scarf around the spot where the head merges into the foot, with a knot and a loose end.
    private func drawScarf(_ ctx: inout GraphicsContext) {
        var clipped = ctx
        clipped.clip(to: Mochi.body)
        var band = Path()
        band.move(to: CGPoint(x: 8, y: 53))
        band.addQuadCurve(to: CGPoint(x: 92, y: 53), control: CGPoint(x: 50, y: 65))
        clipped.stroke(band, with: .linearGradient(Gradient(colors: [Mochi.color(accentHex, factor: 0.7), accent, Mochi.color(accentHex, factor: 1.12)]),
                                                   startPoint: CGPoint(x: 0, y: 58), endPoint: CGPoint(x: 100, y: 58)),
                       style: StrokeStyle(lineWidth: 7.5, lineCap: .round))
        var fold = Path()
        fold.move(to: CGPoint(x: 14, y: 52)); fold.addQuadCurve(to: CGPoint(x: 86, y: 52), control: CGPoint(x: 50, y: 62.5))
        clipped.stroke(fold, with: .color(.white.opacity(0.16)), lineWidth: 1)
        solid(clipped, Path(roundedRect: CGRect(x: 63, y: 59, width: 8, height: 13), cornerRadius: 3, style: .continuous), hex: accentHex)
        solid(clipped, Path(ellipseIn: CGRect(x: 61, y: 55.5, width: 11, height: 7.5)), hex: accentHex)
    }

    private func drawFreckles(_ ctx: inout GraphicsContext, ink: Color) {
        for side in [-1.0, 1.0] {
            for (dx, dy) in [(19.0, 49.0), (23.0, 52.5), (26.5, 48.5)] {
                ctx.fill(Path(ellipseIn: CGRect(x: 50 + side * dx - 1.1, y: dy, width: 2.2, height: 2.2)), with: .color(ink.opacity(0.4)))
            }
        }
    }

    private func drawMoustache(_ ctx: inout GraphicsContext, ink: Color) {
        var path = Path()
        for side in [-1.0, 1.0] {
            path.move(to: CGPoint(x: 50, y: 53.5))
            path.addCurve(to: CGPoint(x: 50 + side * 14, y: 52), control1: CGPoint(x: 50 + side * 5, y: 49), control2: CGPoint(x: 50 + side * 11, y: 56))
            path.addCurve(to: CGPoint(x: 50, y: 53.5), control1: CGPoint(x: 50 + side * 10, y: 60), control2: CGPoint(x: 50 + side * 4, y: 57))
        }
        ctx.fill(path, with: .color(ink))
    }

    private func drawBadge(_ ctx: inout GraphicsContext) {
        var star = Path()
        for i in 0..<10 {
            let radius: CGFloat = i % 2 == 0 ? 6.4 : 2.7
            let angle = CGFloat(i) * .pi / 5 - .pi / 2
            let point = CGPoint(x: 73 + cos(angle) * radius, y: 59 + sin(angle) * radius)
            if i == 0 { star.move(to: point) } else { star.addLine(to: point) }
        }
        star.closeSubpath()
        ctx.fill(star, with: .color(Color(.sRGB, red: 1, green: 0.8, blue: 0.25)))
        ctx.stroke(star, with: .color(.black.opacity(0.25)), lineWidth: 0.6)
    }

    private func drawSprout(_ ctx: inout GraphicsContext) {
        let leaf = Color(.sRGB, red: 0.2, green: 0.78, blue: 0.45)
        var stem = Path()
        stem.move(to: CGPoint(x: 50, y: 7))
        stem.addQuadCurve(to: CGPoint(x: 51, y: -6), control: CGPoint(x: 48, y: 0))
        ctx.stroke(stem, with: .color(leaf.opacity(0.9)), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
        for (tip, control) in [(CGPoint(x: 38, y: -12), CGPoint(x: 40, y: -2)), (CGPoint(x: 63, y: -13), CGPoint(x: 62, y: -2))] {
            var blade = Path()
            blade.move(to: CGPoint(x: 51, y: -5))
            blade.addQuadCurve(to: tip, control: control)
            blade.addQuadCurve(to: CGPoint(x: 51, y: -5), control: CGPoint(x: (tip.x + 51) / 2, y: tip.y - 4))
            ctx.fill(blade, with: .linearGradient(Gradient(colors: [leaf, Color(.sRGB, red: 0.1, green: 0.55, blue: 0.3)]),
                                                  startPoint: tip, endPoint: CGPoint(x: 51, y: -5)))
        }
    }
}

/// Group picture of up to three mochis, side by side without overlap.
struct GroupAvatar: View {
    let keys: [String]
    let size: CGFloat
    var round = false
    var body: some View {
        let tile = size * (keys.count > 1 ? 0.48 : 1), shift = size * 0.26
        let spots: [CGPoint] = keys.count == 1 ? [.zero] : keys.count > 2
            ? [CGPoint(x: 0, y: -shift), CGPoint(x: -shift, y: shift), CGPoint(x: shift, y: shift)]
            : [CGPoint(x: -shift, y: 0), CGPoint(x: shift, y: 0)]
        ZStack {
            ForEach(Array(keys.prefix(3).enumerated()), id: \.offset) { index, key in
                MochiAvatar(key: key, size: tile, round: round)
                    .offset(x: spots[index].x, y: spots[index].y)
            }
        }.frame(width: size, height: size).accessibilityHidden(true)
    }
}
