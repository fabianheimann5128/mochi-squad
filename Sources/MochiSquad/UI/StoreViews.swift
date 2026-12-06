import SwiftUI

/// The store's name in one place.
enum Store {
    static var name: String { t("App Store", "App Store") }
}

/// An app's or a skill's icon: a rounded square in its two colours with its symbol, lit from the top.
struct StoreIcon: View {
    let symbol: String
    let colors: (String, String)
    var size: CGFloat = 56

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size * 0.235, style: .continuous)
        ZStack {
            shape.fill(LinearGradient(colors: [Mochi.color(colors.0, factor: 1.05), Mochi.color(colors.1, factor: 0.85)],
                                      startPoint: .topLeading, endPoint: .bottomTrailing))
            shape.fill(LinearGradient(colors: [.white.opacity(0.22), .clear], startPoint: .top, endPoint: .center))
            Image(systemName: symbol).font(.system(size: size * 0.42, weight: .semibold)).foregroundStyle(.white)
                .shadow(color: .black.opacity(0.18), radius: 2, y: 1)
        }
        .frame(width: size, height: size)
        .overlay { shape.strokeBorder(.white.opacity(0.16), lineWidth: 1) }
        .shadow(color: Mochi.color(colors.0).opacity(0.28), radius: size * 0.22, y: size * 0.08)
    }
}

/// The button of a store entry: get, open, learned, update.
struct StoreButton: View {
    let title: String
    var prominent = true
    var done = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title).font(.system(size: 12.5, weight: .bold)).lineLimit(1).fixedSize()
                .foregroundStyle(done ? Desk.dim : prominent ? Desk.onAccentFill : Desk.accent)
                .padding(.horizontal, 16).frame(height: 28)
                .background(done ? Desk.hover : prominent ? Desk.accentFill : Desk.accent.opacity(0.14), in: Capsule())
        }
        .buttonStyle(.press).disabled(done)
    }
}

/// One entry in a grid: icon, name, a line about it, the button. Like a row in an app store.
struct StoreRow: View {
    let symbol: String
    let colors: (String, String)
    let name: String
    let kind: String
    let tagline: String
    let button: StoreButton
    let open: () -> Void
    @State private var hovered = false

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            StoreIcon(symbol: symbol, colors: colors, size: 58)
            VStack(alignment: .leading, spacing: 3) {
                Text(name).font(.system(size: 14.5, weight: .semibold)).foregroundStyle(Desk.text).lineLimit(1)
                Text(kind).font(.system(size: 11.5, weight: .medium)).foregroundStyle(Desk.faint).lineLimit(1)
                Text(tagline).font(.system(size: 12.5)).foregroundStyle(Desk.dim).lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 2)
            }
            Spacer(minLength: 8)
            button
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(hovered ? Desk.hover : Desk.selected, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.white.opacity(hovered ? 0.14 : 0.07)) }
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .onTapGesture(perform: open)
        .onHover { hovered = $0 }
        .animation(.easeOut(duration: 0.15), value: hovered)
    }
}

/// The big card at the top of the store: calm surface, the colour only as a glow, the icon, and a preview of what
/// the entry does on the right.
struct StoreHero<Preview: View>: View {
    let eyebrow: String
    let symbol: String
    let colors: (String, String)
    let name: String
    let tagline: String
    let button: StoreButton
    var more: (() -> Void)?
    @ViewBuilder var preview: () -> Preview

    var body: some View {
        let glow = Mochi.color(colors.0)
        HStack(alignment: .center, spacing: 36) {
            VStack(alignment: .leading, spacing: 18) {
                Text(eyebrow).font(.system(size: 11.5, weight: .bold)).textCase(.uppercase).tracking(1.1)
                    .foregroundStyle(Mochi.color(colors.0, factor: 1.25))
                HStack(alignment: .center, spacing: 18) {
                    StoreIcon(symbol: symbol, colors: colors, size: 76)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(name).font(.system(size: 32, weight: .bold)).foregroundStyle(Desk.text).lineLimit(1).minimumScaleFactor(0.7)
                        Text(t("Free · by Mochi Squad", "Kostenlos · von Mochi Squad")).font(.system(size: 12.5, weight: .medium)).foregroundStyle(Desk.faint)
                    }
                }
                Text(tagline).font(.system(size: 15)).foregroundStyle(Desk.dim).lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true).frame(maxWidth: 420, alignment: .leading)
                HStack(spacing: 10) {
                    button
                    if let more {
                        Button(action: more) {
                            Text(t("Learn more", "Mehr erfahren")).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(Desk.text)
                                .padding(.horizontal, 16).frame(height: 28).background(Desk.hover, in: Capsule())
                                .overlay { Capsule().strokeBorder(Desk.edge) }
                        }.buttonStyle(.press)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            ViewThatFits(in: .horizontal) {
                preview().frame(width: 430)
                Color.clear.frame(width: 0, height: 0)
            }
        }
        .padding(34)
        .background {
            ZStack {
                Desk.selected
                RadialGradient(colors: [glow.opacity(0.22), .clear], center: UnitPoint(x: 0.95, y: 0), startRadius: 0, endRadius: 520)
                RadialGradient(colors: [Mochi.color(colors.1).opacity(0.12), .clear], center: UnitPoint(x: 0.1, y: 1.1), startRadius: 0, endRadius: 420)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Color.white.opacity(0.09)) }
    }
}

/// A quiet sketch of the applications app for the hero: its pipeline with empty cards, no invented numbers.
struct ApplicationsSketch: View {
    var body: some View {
        let stages: [JobApplication.Stage] = [.sent, .received, .talking, .offer]
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                ForEach([t("Overview", "Übersicht"), t("Pipeline", "Pipeline"), t("All", "Alle"), t("Sending plan", "Versandplan")], id: \.self) { tab in
                    Text(tab).font(.system(size: 10, weight: tab == t("Pipeline", "Pipeline") ? .semibold : .medium))
                        .foregroundStyle(tab == t("Pipeline", "Pipeline") ? Desk.text : Desk.faint)
                        .padding(.horizontal, 8).frame(height: 20)
                        .background(tab == t("Pipeline", "Pipeline") ? Desk.pillSelected : .clear, in: Capsule())
                }
            }
            HStack(alignment: .top, spacing: 8) {
                ForEach(Array(stages.enumerated()), id: \.offset) { index, stage in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Circle().fill(stage.tint).frame(width: 5, height: 5)
                            Text(stage.title).font(.system(size: 9.5, weight: .semibold)).foregroundStyle(Desk.dim).lineLimit(1)
                        }
                        ForEach(0..<max(1, 4 - index), id: \.self) { card in
                            VStack(alignment: .leading, spacing: 5) {
                                HStack(spacing: 5) {
                                    RoundedRectangle(cornerRadius: 3).fill(Color(hue: Double((index * 3 + card) % 7) / 7, saturation: 0.4, brightness: 0.45)).frame(width: 12, height: 12)
                                    Capsule().fill(Desk.text.opacity(0.55)).frame(width: CGFloat(34 + (card * 13 + index * 7) % 26), height: 5)
                                }
                                Capsule().fill(Desk.text.opacity(0.18)).frame(height: 4)
                                Capsule().fill(Desk.text.opacity(0.12)).frame(width: 40, height: 4)
                            }
                            .padding(7)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Desk.card, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                            .overlay { RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(index == 2 && card == 0 ? stage.tint.opacity(0.7) : Desk.edge) }
                        }
                    }
                    .padding(6)
                    .frame(maxWidth: .infinity, alignment: .top)
                    .background(Desk.canvas.opacity(0.6), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                }
            }
        }
        .padding(14)
        .background(Desk.canvas, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.white.opacity(0.1)) }
        .shadow(color: .black.opacity(0.45), radius: 24, y: 14)
        .rotation3DEffect(.degrees(-6), axis: (x: 0, y: 1, z: 0), perspective: 0.6)
        .accessibilityHidden(true)
    }
}

/// A skill's steps for the hero: who does what, in order.
struct SkillStepsSketch: View {
    let skill: SkillListing

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(skill.members.prefix(5).enumerated()), id: \.offset) { index, member in
                HStack(spacing: 12) {
                    Text("\(index + 1)").font(.system(size: 11, weight: .bold).monospacedDigit()).foregroundStyle(Desk.onAccentFill)
                        .frame(width: 22, height: 22).background(Mochi.color(index % 2 == 0 ? skill.palette.0 : skill.palette.1, factor: 0.9), in: Circle())
                    VStack(alignment: .leading, spacing: 2) {
                        Text(member.job.text).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(Desk.text).lineLimit(1)
                        if let handoff = member.handoff {
                            Text(handoff.text).font(.system(size: 11)).foregroundStyle(Desk.faint).lineLimit(1)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 8)
                if index < min(skill.members.count, 5) - 1 {
                    Rectangle().fill(Desk.edge).frame(width: 1, height: 8).padding(.leading, 11)
                }
            }
        }
        .padding(16)
        .background(Desk.canvas, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.white.opacity(0.1)) }
        .accessibilityHidden(true)
    }
}
