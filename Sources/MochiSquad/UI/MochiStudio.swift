import SwiftUI

/// Dressing up a Mochi: one tab per part (shape, head, eyes, extra, colour), each choice shown on the agent's own
/// Mochi, so the user sees the result before picking it.
struct MochiStudio: View {
    @Binding var key: String
    @State private var tab = Tab.head
    @Environment(\.accessibilityReduceMotion) private var still

    enum Tab: CaseIterable { case build, head, eyes, extra, colour
        var title: String {
            switch self {
            case .build: return t("Shape", "Form")
            case .head: return t("Head", "Kopf")
            case .eyes: return t("Eyes", "Augen")
            case .extra: return "Extra"
            case .colour: return t("Colour", "Farbe")
            }
        }
    }

    private var look: MochiLook { MochiLook(key: key) }
    /// With "Reduce motion" the Mochi changes without springing.
    private var spring: Animation? { still ? nil : .spring(response: 0.35, dampingFraction: 0.7) }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 16) {
                MochiAvatar(key: key, size: 76, working: true)
                    .id(key)
                    .transition(still ? .opacity : .scale(scale: 0.85).combined(with: .opacity))
                VStack(alignment: .leading, spacing: 8) {
                    Text(t("Dress up your Mochi", "Mochi gestalten")).font(.system(size: 15, weight: .semibold))
                    HStack(spacing: 8) {
                        Button { withAnimation(spring) { key = MochiLook.random().key } } label: {
                            Label(t("Surprise me", "Überrasch mich"), systemImage: "dice")
                        }.buttonStyle(.pill)
                        Text("\(Self.variety.formatted()) " + t("combinations", "Kombinationen")).font(.system(size: 11.5)).foregroundStyle(Desk.faint)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(18)
            .animation(spring, value: key)
            PillPicker(selection: $tab, options: Tab.allCases.map { ($0, $0.title) }).padding(.horizontal, 18)
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(66), spacing: 8), count: 6), spacing: 8) {
                    switch tab {
                    case .build: ForEach(MochiLook.Build.allCases, id: \.self) { build in cell(Self.builds[build.rawValue], with: { $0.build = build }, chosen: look.build == build) }
                    case .head: ForEach(MochiLook.Top.allCases, id: \.self) { top in cell(Self.tops[top.rawValue], with: { $0.top = top }, chosen: look.top == top) }
                    case .eyes: ForEach(MochiLook.Eyes.allCases, id: \.self) { eyes in cell(Self.eyes[eyes.rawValue], with: { $0.eyes = eyes }, chosen: look.eyes == eyes) }
                    case .extra: ForEach(MochiLook.Extra.allCases, id: \.self) { extra in cell(Self.extras[extra.rawValue], with: { $0.extra = extra }, chosen: look.extra == extra) }
                    case .colour: ForEach(MochiLook.palette, id: \.hex) { colour in cell(colour.name, with: { $0.hex = colour.hex }, chosen: look.hex == colour.hex) }
                    }
                }
                .padding(18)
                .id(tab)
                .transition(.opacity)
            }
            .frame(height: 300)
            .animation(still ? nil : .easeOut(duration: 0.18), value: tab)
        }
        .frame(width: 470)
        .background(Desk.dialog)
    }

    private func cell(_ name: String, with change: @escaping (inout MochiLook) -> Void, chosen: Bool) -> some View {
        var next = look
        change(&next)
        let candidate = next.key
        return Button { withAnimation(spring) { key = candidate } } label: {
            VStack(spacing: 4) {
                MochiAvatar(key: candidate, size: 50)
                Text(name).font(.system(size: 10)).foregroundStyle(chosen ? Desk.text : Desk.dim).lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(width: 66, height: 72)
            .background(chosen ? Desk.accent.opacity(0.16) : Color.clear, in: RoundedRectangle(cornerRadius: 12))
            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(chosen ? Desk.accent : .clear, lineWidth: 1.5) }
            // The choice shows without colour too: a tick in the corner.
            .overlay(alignment: .topTrailing) {
                if chosen {
                    Image(systemName: "checkmark.circle.fill").font(.system(size: 13)).foregroundStyle(Desk.onPrimary, Desk.accent)
                        .padding(4).accessibilityHidden(true)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.press).help(name).accessibilityLabel(name)
        .accessibilityAddTraits(chosen ? .isSelected : [])
        .accessibilityValue(chosen ? t("Chosen", "Ausgewählt") : "")
    }

    /// How many different Mochis the kit makes.
    static var variety: Int {
        MochiLook.Build.allCases.count * MochiLook.Top.allCases.count * MochiLook.Eyes.allCases.count * MochiLook.Extra.allCases.count * MochiLook.palette.count
    }

    // Names of the parts, in the order of their raw values.
    static var builds: [String] {
        [t("Classic", "Klassisch"), t("Tall", "Groß"), t("Wide", "Breit"), t("Small", "Klein"), t("Slim", "Schlank"), t("Flat", "Platt"), "Mini"]
    }
    static var tops: [String] {
        [t("None", "Nichts"), t("Bear ears", "Bärenohren"), t("Cat ears", "Katzenohren"), t("Bunny ears", "Hasenohren"), t("Antenna", "Antenne"),
         t("Little horns", "Hörnchen"), t("Tuft of hair", "Haarbüschel"), t("Sprout", "Sprössling"), t("Headphones", "Kopfhörer"), "Cap",
         t("Beanie", "Mütze"), t("Crown", "Krone"), t("Propeller hat", "Propellermütze"), t("Flower", "Blume"), t("Spikes", "Stacheln"),
         t("Wizard hat", "Zauberhut"), t("Top hat", "Zylinder"), t("Halo", "Heiligenschein"), t("Unicorn", "Einhorn"), t("Chef's hat", "Kochmütze"),
         t("Headband", "Stirnband"), t("Party hat", "Partyhut"), t("Leaf", "Blatt")]
    }
    static var eyes: [String] {
        ["Oval", t("Happy", "Fröhlich"), t("Winking", "Zwinkern"), t("Big", "Groß"), t("Sleepy", "Verschlafen"), t("Shiny", "Glänzend"),
         t("Focused", "Konzentriert"), t("Stars", "Sterne"), t("Hearts", "Herzen"), t("Dots", "Pünktchen"), t("Squeezed", "Zugekniffen"),
         "Anime", t("Lashes", "Wimpern"), t("Buttons", "Knopfaugen")]
    }
    static var extras: [String] {
        [t("None", "Nichts"), t("Glasses", "Brille"), t("Rosy cheeks", "Bäckchen"), t("Bow", "Schleife"), t("Scarf", "Schal"),
         t("Freckles", "Sommersprossen"), t("Moustache", "Schnurrbart"), t("Star", "Stern"), t("Sunglasses", "Sonnenbrille"), t("Bow tie", "Fliege"),
         t("Monocle", "Monokel"), t("Tongue", "Zunge"), t("Plaster", "Pflaster"), t("Pearls", "Perlenkette"), t("Sweat drop", "Schweißtropfen"),
         t("Whiskers", "Schnurrhaare")]
    }
}
