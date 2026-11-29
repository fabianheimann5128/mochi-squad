import AppKit
import SwiftUI

/// Instead of the client's raw "API Error: 400 … version … or newer is required": one sentence on what is wrong and a
/// button that updates the program. Nothing is updated without that click. If the update does not work, the card
/// offers another model the installed version can run, and the official install command to copy.
struct ClientUpdateCard: View {
    let outdated: OutdatedClient
    /// Models to offer when the update fails, as (id, name); empty in the settings.
    var models: [(id: String, label: String)] = []
    var pickModel: ((String) -> Void)? = nil
    /// After a good update: start the agent's session again.
    let restart: () -> Void
    var compact = false
    @ObservedObject private var updater = ClientUpdater.shared
    @State private var details = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: symbol).font(.system(size: 14, weight: .semibold)).foregroundStyle(tint)
                    .frame(width: 34, height: 34).background(tint.opacity(0.15), in: Circle())
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.system(size: 14.5, weight: .semibold))
                    Text(text).font(.system(size: 13)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                }
            }
            controls
        }
        .padding(compact ? 14 : 18).frame(maxWidth: 560, alignment: .leading)
        .background(Desk.card, in: RoundedRectangle(cornerRadius: compact ? 12 : 18, style: .continuous))
    }

    private var program: String { outdated.provider.title }
    private var phase: ClientUpdater.Phase { updater.phase(outdated.provider) }
    private var route: ClientStatus.UpdateRoute? { updater.routes[outdated.provider] }
    /// Only by hand: the program belongs to another app, or the update would need admin rights.
    private var byHand: Bool { route.map { !$0.automatic } ?? false }

    private var symbol: String {
        if case .updated = phase { return "checkmark.circle.fill" }
        return "arrow.down.circle.fill"
    }
    private var tint: Color {
        if case .updated = phase { return Desk.success }
        return Desk.warning
    }

    private var title: String {
        switch phase {
        case .running: return t("Updating \(program) …", "\(program) wird aktualisiert …")
        case .updated(let version): return t("\(program) updated to \(version)", "\(program) auf \(version) aktualisiert")
        case .failed: return t("The update did not work", "Das Update hat nicht geklappt")
        case .idle: return t("An update is needed", "Ein Update ist nötig")
        }
    }

    private var text: String {
        switch phase {
        case .running: return t("This can take a minute. You can keep working meanwhile.", "Das kann eine Minute dauern. Du kannst solange weiterarbeiten.")
        case .updated: return t("The session starts again with the new version.", "Die Sitzung startet mit der neuen Version neu.")
        case .failed(let report) where report.manual == true:
            return outdated.text + " " + t("Mochi Squad cannot update it by itself here. Do this once:", "Mochi Squad kann es hier nicht selbst aktualisieren. Mach das einmal:")
        case .failed: return outdated.text + " " + t("You can pick another model for now or install \(program) afresh.",
                                                       "Du kannst vorerst ein anderes Modell wählen oder \(program) neu installieren.")
        case .idle:
            return outdated.text + (byHand ? " " + t("Do this once:", "Mach das einmal:") : "")
        }
    }

    @ViewBuilder private var controls: some View {
        switch phase {
        case .running:
            ProgressView().controlSize(.small)
        case .updated:
            EmptyView()
        case .failed(let report):
            if report.manual == true || !report.instruction.isEmpty && byHand { CopyLine(text: report.instruction) }
            HStack(spacing: 10) {
                modelMenu
                Button(t("Try again", "Nochmal versuchen"), action: run).buttonStyle(.pill)
                if !report.output.isEmpty {
                    Button(details ? t("Hide details", "Details ausblenden") : t("Details", "Details")) {
                        withAnimation(.easeOut(duration: 0.15)) { details.toggle() }
                    }.buttonStyle(.press).font(.system(size: 12)).foregroundStyle(Desk.faint)
                }
            }
            if report.manual != true { reinstall }
            if details, !report.output.isEmpty {
                Text(report.output).font(.system(size: 12, design: .monospaced)).foregroundStyle(Desk.text.opacity(0.8)).lineLimit(10)
                    .textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 12).padding(.vertical, 10)
                    .background(Desk.canvas.opacity(0.6), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        case .idle:
            if byHand, let route {
                CopyLine(text: route.instruction)
                HStack(spacing: 10) {
                    Button(t("Check again", "Erneut prüfen")) { Task { await updater.refresh() } }.buttonStyle(.pill)
                    modelMenu
                }
            } else {
                HStack(spacing: 10) {
                    Button(t("Update now", "Jetzt aktualisieren"), action: run).buttonStyle(.primaryPill)
                    modelMenu
                }
            }
        }
    }

    /// The official install command (Claude Code) or the program's own line (Codex), to paste into Terminal.
    @ViewBuilder private var reinstall: some View {
        let line = outdated.provider == .claude ? ClientCheck.claudeInstall : (route?.instruction ?? "")
        if !line.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text(t("Or install \(program) afresh: paste this line into the Terminal app, press Return, then click “Try again”.",
                       "Oder installiere \(program) neu: Füge diese Zeile in die App Terminal ein, drück Return und klick dann auf „Nochmal versuchen“."))
                    .font(.system(size: 12.5)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                CopyLine(text: line)
            }
        }
    }

    @ViewBuilder private var modelMenu: some View {
        if let pickModel, !models.isEmpty {
            Menu(t("Choose another model", "Anderes Modell wählen")) {
                ForEach(models, id: \.id) { model in Button(model.label) { pickModel(model.id) } }
            }.menuStyle(.borderlessButton).fixedSize().font(.system(size: 13))
        }
    }

    private func run() {
        let provider = outdated.provider, required = outdated.required
        Task {
            guard await updater.update(provider) else { return }
            // Updated, but still too old for this model: nothing to restart, the card stays with its other ways out.
            if let required, let now = updater.versions[provider], now < required { return }
            restart()
            // The card goes once the new session runs; a later outdated model starts from the beginning again.
            try? await Task.sleep(for: .seconds(4))
            updater.reset(provider)
        }
    }
}

/// One line to copy, such as an install command, with a copy button.
private struct CopyLine: View {
    let text: String
    @State private var copied = false

    var body: some View {
        HStack(spacing: 8) {
            Text(text).font(.system(size: 12, design: .monospaced)).foregroundStyle(Desk.text.opacity(0.85))
                .textSelection(.enabled).lineLimit(2).frame(maxWidth: .infinity, alignment: .leading)
            Button(copied ? t("Copied", "Kopiert") : t("Copy", "Kopieren")) {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(text, forType: .string)
                copied = true
            }.buttonStyle(.pill)
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(Desk.canvas.opacity(0.6), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}
