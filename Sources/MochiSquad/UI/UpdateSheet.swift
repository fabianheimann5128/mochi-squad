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
            Text("1").font(.system(size: 10, weight: .bold).monospacedDigit()).foregroundStyle(.white)
                .padding(.horizontal, 4).frame(minWidth: 16, minHeight: 16).background(Desk.accent, in: Capsule())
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
            icon.padding(.top, 30)
            Group {
                switch step {
                case .ask: ask
                case .looking: working(t("Looking for a new version …", "Ich schaue nach einer neuen Version …"), progress: nil)
                case .loading: loading
                case .installing:
                    working(t("Installing. Mochi Squad restarts in a moment.", "Wird installiert. Mochi Squad startet gleich neu."), progress: nil)
                case .current: current
                case .failed: failed
                }
            }
            .transition(.opacity.combined(with: .offset(y: 6)))
        }
        .frame(width: 420)
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: step)
        .interactiveDismissDisabled(updates.phase == .installing)
    }

    private var icon: some View {
        Image(nsImage: NSApp.applicationIconImage ?? NSImage())
            .resizable().frame(width: 76, height: 76)
            .overlay(alignment: .bottomTrailing) {
                Image(systemName: "arrow.down").font(.system(size: 12, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 26, height: 26).background(Desk.accent, in: Circle())
                    .overlay { Circle().strokeBorder(Desk.dialog, lineWidth: 3) }
                    .offset(x: 2, y: 2)
            }
            .accessibilityHidden(true)
    }

    private func title(_ text: String) -> some View {
        Text(text).font(.system(size: 20, weight: .semibold)).padding(.top, 16)
    }

    private func line(_ text: String) -> some View {
        Text(text).font(.system(size: 13.5)).foregroundStyle(Desk.dim).multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true).padding(.top, 6).padding(.horizontal, 32)
    }

    private func buttons<Main: View>(@ViewBuilder _ content: () -> Main) -> some View {
        HStack(spacing: 10) { content() }.padding(.top, 24).padding(.bottom, 26)
    }

    private var ask: some View {
        VStack(spacing: 0) {
            title(t("A new update is here", "Ein neues Update ist da"))
            line(t("Mochi Squad \(updates.version ?? "") is ready. Shall I download and install it now? The app restarts briefly afterwards.",
                   "Mochi Squad \(updates.version ?? "") ist fertig. Soll ich es jetzt laden und installieren? Danach startet die App kurz neu."))
            if !updates.notes.isEmpty {
                VStack(alignment: .leading, spacing: 7) {
                    ForEach(updates.notes, id: \.self) { note in
                        HStack(alignment: .firstTextBaseline, spacing: 9) {
                            Circle().fill(Desk.accent).frame(width: 5, height: 5).alignmentGuide(.firstTextBaseline) { $0[.bottom] + 3 }
                            Text(note).font(.system(size: 13)).foregroundStyle(Desk.text).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14).background(Color(white: 0.96).opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal, 28).padding(.top, 18)
            }
            if manager.runningCount > 0 {
                Label(manager.runningCount == 1
                      ? t("One task is running; the restart interrupts it.", "Eine Aufgabe läuft gerade; der Neustart unterbricht sie.")
                      : t("\(manager.runningCount) tasks are running; the restart interrupts them.", "\(manager.runningCount) Aufgaben laufen gerade; der Neustart unterbricht sie."),
                      systemImage: "exclamationmark.circle")
                    .font(.system(size: 12.5)).foregroundStyle(Desk.warning).padding(.top, 14).padding(.horizontal, 28)
            }
            buttons {
                Button(t("No", "Nein")) { updates.later() }.keyboardShortcut(.cancelAction)
                Button(t("Yes, update", "Ja, aktualisieren")) { updates.install() }.buttonStyle(.primaryPill).keyboardShortcut(.defaultAction)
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
            Group {
                if let fraction {
                    ProgressView(value: fraction).tint(Desk.accent)
                        .animation(.easeOut(duration: 0.25), value: fraction)
                } else {
                    ProgressView().progressViewStyle(.linear).tint(Desk.accent)
                }
            }
            .padding(.horizontal, 44).padding(.top, 18)
            Text(fraction.map { "\(Int(($0 * 100).rounded())) %" } ?? " ")
                .font(.system(size: 12).monospacedDigit()).foregroundStyle(Desk.dim).padding(.top, 8)
                .contentTransition(.numericText())
            buttons { Button(t("Cancel", "Abbrechen")) { updates.later() }.keyboardShortcut(.cancelAction) }
        }
    }

    private func working(_ text: String, progress: Double?) -> some View {
        VStack(spacing: 0) {
            ProgressView().controlSize(.small).padding(.top, 22)
            line(text).padding(.top, 6).padding(.bottom, 34)
        }
    }

    private var current: some View {
        VStack(spacing: 0) {
            title(t("All up to date", "Alles aktuell"))
            line(t("You are using the newest version (\(Feedback.appVersion)).", "Du nutzt die neueste Version (\(Feedback.appVersion))."))
            buttons { Button(t("Done", "Fertig")) { updates.later() }.buttonStyle(.primaryPill).keyboardShortcut(.defaultAction) }
        }
    }

    private var failed: some View {
        let reason: String = { if case .failed(let text) = updates.phase { return text }; return "" }()
        return VStack(spacing: 0) {
            title(t("That did not work", "Das hat nicht geklappt"))
            line(reason)
            buttons {
                Button(t("Close", "Schließen")) { updates.later() }.keyboardShortcut(.cancelAction)
                if updates.waiting {
                    Button(t("Try again", "Noch einmal")) { updates.install() }.buttonStyle(.primaryPill).keyboardShortcut(.defaultAction)
                }
            }
        }
    }
}
