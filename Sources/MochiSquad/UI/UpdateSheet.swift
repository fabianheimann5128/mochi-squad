import SwiftUI

/// The round update button in the rail, above the plan gauge: only while a new version waits. The "1" is the same
/// badge the running tasks use.
struct UpdateBadge: View {
    @ObservedObject var updates = Updates.shared
    @State private var hovered = false
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        let label = t("Update available: Mochi Squad \(updates.version ?? "")", "Update da: Mochi Squad \(updates.version ?? "")")
        Button { updates.open() } label: {
            Image(systemName: updates.busy ? "arrow.triangle.2.circlepath" : "arrow.down")
                .font(.system(size: 15, weight: .semibold)).foregroundStyle(Desk.accent)
                .symbolEffect(.pulse, options: .repeating, isActive: updates.busy && !still)
                .frame(width: 40, height: 40)
                .background(Desk.accent.opacity(hovered ? 0.24 : 0.16), in: Circle())
                .overlay { Circle().strokeBorder(Desk.accent.opacity(0.45)) }
                .contentShape(Circle())
        }
        .buttonStyle(.press)
        .overlay(alignment: .topTrailing) {
            Text("1").font(.system(size: 10, weight: .bold).monospacedDigit()).foregroundStyle(Desk.onAccentFill)
                .padding(.horizontal, 4).frame(minWidth: 16, minHeight: 16).background(Desk.accentFill, in: Capsule())
                .overlay { Capsule().strokeBorder(Desk.canvas, lineWidth: 2) }
                .offset(x: 3, y: -3).allowsHitTesting(false)
        }
        .help(label).accessibilityLabel(label)
        .onHover { hovered = $0 }
        .animation(.easeOut(duration: 0.15), value: hovered)
    }
}

/// "A new version is here": one friendly question with Yes and No, then the progress until the restart.
struct UpdateSheet: View {
    @ObservedObject var updates = Updates.shared
    @EnvironmentObject private var manager: SessionManager
    @Environment(\.accessibilityReduceMotion) private var still

    private enum Step: Equatable { case ask, looking, loading, installing, current, failed }

    private var step: Step {
        switch updates.phase {
        case .looking: return .looking
        case .downloading, .unpacking: return .loading
        case .installing: return .installing
        case .upToDate: return .current
        case .failed: return .failed
        case .idle: return updates.waiting ? .ask : .current
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            hero.padding(.top, 34)
            Group {
                switch step {
                case .ask: ask
                case .looking: working(t("Looking for a new version …", "Ich schaue nach einer neuen Version …"))
                case .loading: loading
                case .installing: working(t("Installing. Mochi Squad restarts in a moment.", "Wird installiert. Mochi Squad startet gleich neu."))
                case .current: current
                case .failed: failed
                }
            }
            .transition(.opacity.combined(with: .offset(y: 6)))
        }
        .padding(.horizontal, 28)
        .frame(width: 400)
        .background(alignment: .top) {
            // A soft glow behind the Mochi, fading into the dialog.
            RadialGradient(colors: [Desk.accent.opacity(0.22), .clear], center: .center, startRadius: 0, endRadius: 170)
                .frame(width: 400, height: 260).offset(y: -40).allowsHitTesting(false)
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: step)
        .interactiveDismissDisabled(updates.phase == .installing)
    }

    /// The user's own coordinator, holding a small "new" sign.
    private var hero: some View {
        let avatar = manager.agents.agents.first(where: \.isCoordinator)?.avatar ?? "mochi:0.2.1.2:FFFFFF"
        // Without its tile: the Mochi stands free in the glow and breathes.
        return TimelineView(.animation(minimumInterval: 1 / 20, paused: still)) { moment in
            let time = moment.date.timeIntervalSinceReferenceDate
            let phase = time.truncatingRemainder(dividingBy: 3.6)
            MochiCanvas(look: MochiLook(key: avatar), breathe: still ? 0 : (1 - cos(time * 2 * .pi / 2.2)) / 2,
                        blink: still || phase >= 0.16 ? 0 : sin(phase / 0.16 * .pi), showsPlate: false)
        }
        .frame(width: 104, height: 104)
            .overlay(alignment: .topTrailing) {
                Image(systemName: "sparkles").font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .background(LinearGradient(colors: [Desk.accent, Desk.accent.opacity(0.75)], startPoint: .top, endPoint: .bottom), in: Circle())
                    .overlay { Circle().strokeBorder(Desk.dialog, lineWidth: 3) }
                    .offset(x: -4, y: 6)
            }
            .accessibilityHidden(true)
    }

    private func title(_ text: String) -> some View {
        Text(text).font(.system(size: 21, weight: .semibold)).multilineTextAlignment(.center).padding(.top, 18)
    }

    private func line(_ text: String) -> some View {
        Text(text).font(.system(size: 13.5)).foregroundStyle(Desk.dim).multilineTextAlignment(.center).lineSpacing(2)
            .fixedSize(horizontal: false, vertical: true).padding(.top, 6)
    }

    /// Two buttons of equal width, side by side.
    private func buttons<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        HStack(spacing: 10) { content() }
            .controlSize(.large)
            .padding(.top, 26).padding(.bottom, 28)
    }

    private var ask: some View {
        VStack(spacing: 0) {
            title(t("A new update is here", "Ein neues Update ist da"))
            Text("Version \(updates.version ?? "")").font(.system(size: 11.5, weight: .semibold).monospacedDigit()).foregroundStyle(Desk.accent)
                .padding(.horizontal, 10).padding(.vertical, 4).background(Desk.accent.opacity(0.14), in: Capsule()).padding(.top, 8)
            line(t("Shall I install it now? Mochi Squad restarts briefly afterwards.",
                   "Soll ich es jetzt installieren? Mochi Squad startet danach kurz neu.")).padding(.top, 6)
            if !updates.notes.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text(t("NEW", "NEU DABEI")).font(.system(size: 10.5, weight: .semibold)).kerning(0.8).foregroundStyle(Desk.faint)
                    ForEach(updates.notes, id: \.self) { note in
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "checkmark").font(.system(size: 10, weight: .bold)).foregroundStyle(Desk.accent)
                                .frame(width: 18, height: 18).background(Desk.accent.opacity(0.14), in: Circle())
                            Text(note).font(.system(size: 13)).foregroundStyle(Desk.text).fixedSize(horizontal: false, vertical: true)
                                .padding(.top, 1)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 22)
            }
            if manager.runningCount > 0 {
                Label(manager.runningCount == 1
                      ? t("One task is running; the restart interrupts it.", "Eine Aufgabe läuft gerade; der Neustart unterbricht sie.")
                      : t("\(manager.runningCount) tasks are running; the restart interrupts them.", "\(manager.runningCount) Aufgaben laufen gerade; der Neustart unterbricht sie."),
                      systemImage: "exclamationmark.circle")
                    .font(.system(size: 12.5)).foregroundStyle(Desk.warning).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 16)
            }
            buttons {
                Button(t("No", "Nein")) { updates.later() }.buttonStyle(WideButton()).keyboardShortcut(.cancelAction)
                Button(t("Yes, update", "Ja, aktualisieren")) { updates.install() }.buttonStyle(WideButton(primary: true)).keyboardShortcut(.defaultAction)
            }
        }
    }

    private var loading: some View {
        let fraction: Double? = {
            switch updates.phase {
            case .downloading(let part): return part
            case .unpacking: return 1
            default: return nil
            }
        }()
        return VStack(spacing: 0) {
            title(t("Downloading the update", "Update wird geladen"))
            GeometryReader { area in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(white: 0.96).opacity(0.08))
                    Capsule().fill(LinearGradient(colors: [Desk.accent.opacity(0.7), Desk.accent], startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(8, area.size.width * (fraction ?? 0.08)))
                        .shadow(color: Desk.accent.opacity(0.5), radius: 6)
                }
            }
            .frame(height: 6)
            .animation(.easeOut(duration: 0.25), value: fraction)
            .padding(.horizontal, 16).padding(.top, 22)
            Text(fraction.map { "\(Int(($0 * 100).rounded())) %" } ?? " ")
                .font(.system(size: 12).monospacedDigit()).foregroundStyle(Desk.dim).padding(.top, 8)
                .contentTransition(.numericText())
            buttons { Button(t("Cancel", "Abbrechen")) { updates.later() }.buttonStyle(WideButton()).keyboardShortcut(.cancelAction) }
        }
    }

    private func working(_ text: String) -> some View {
        VStack(spacing: 0) {
            ProgressView().controlSize(.small).padding(.top, 22)
            line(text).padding(.top, 6).padding(.bottom, 34)
        }
    }

    private var current: some View {
        VStack(spacing: 0) {
            title(t("All up to date", "Alles aktuell"))
            line(t("You are using the newest version (\(Feedback.appVersion)).", "Du nutzt die neueste Version (\(Feedback.appVersion))."))
            buttons { Button(t("Done", "Fertig")) { updates.later() }.buttonStyle(WideButton(primary: true)).keyboardShortcut(.defaultAction) }
        }
    }

    private var failed: some View {
        let reason: String = { if case .failed(let text) = updates.phase { return text }; return "" }()
        return VStack(spacing: 0) {
            title(t("That did not work", "Das hat nicht geklappt"))
            line(reason)
            buttons {
                Button(t("Close", "Schließen")) { updates.later() }.buttonStyle(WideButton()).keyboardShortcut(.cancelAction)
                if updates.waiting {
                    Button(t("Try again", "Noch einmal")) { updates.install() }.buttonStyle(WideButton(primary: true)).keyboardShortcut(.defaultAction)
                }
            }
        }
    }
}

/// The dialog's two answers: equally wide, a little taller than the app's pills.
private struct WideButton: ButtonStyle {
    var primary = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 13.5, weight: primary ? .semibold : .medium)).lineLimit(1)
            .foregroundStyle(primary ? Desk.onPrimary : Desk.text)
            .frame(maxWidth: .infinity, minHeight: 38)
            .background(primary ? Desk.primary : Desk.hover, in: Capsule())
            .overlay { if !primary { Capsule().strokeBorder(Desk.edge) } }
            .opacity(configuration.isPressed ? 0.85 : 1)
            .contentShape(Capsule())
            .pressFeel(configuration.isPressed)
    }
}
