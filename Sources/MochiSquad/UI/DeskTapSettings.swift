import AppKit
import DeskTapCore
import SwiftUI

/// Settings › Desk taps: the switch, the desk with its four zones (calibration happens right on it) and what each
/// zone does.
struct DeskTapSection: View {
    @ObservedObject private var center = DeskTapCenter.shared
    @EnvironmentObject private var routines: RoutineStore

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            SettingsGroup(footer: center.config.enabled ? statusLine : nil) {
                SettingsRow(title: t("Tap the desk to control Mochi", "Mit Tippen auf den Tisch Mochi steuern"),
                            detail: t("The four spots beside your MacBook become buttons.", "Die vier Stellen neben deinem MacBook werden zu Knöpfen."),
                            more: t("Mochi listens through the MacBook's own microphone and tells from the sound where you tapped. Nothing is recorded or sent: each tap is recognised on this Mac and forgotten.\n\nWhile it is on, macOS shows the microphone in the menu bar. While you dictate, Mochi pauses listening for taps.\n\nWorks best on a solid wooden desk, with the MacBook always in the same place. If you move it, calibrate again.",
                                    "Mochi hört über das eingebaute Mikrofon des MacBooks zu und erkennt am Klang, wo du getippt hast. Nichts wird aufgenommen oder verschickt: Jeder Tipp wird auf diesem Mac erkannt und gleich vergessen.\n\nSolange es an ist, zeigt macOS das Mikrofon in der Menüleiste. Während du diktierst, hört Mochi nicht auf Tipps.\n\nAm besten auf einem festen Holztisch, mit dem MacBook immer an derselben Stelle. Stellst du es um, kalibrierst du neu."),
                            divider: false) {
                    Toggle("", isOn: Binding(get: { center.config.enabled }, set: { center.setEnabled($0) }))
                        .toggleStyle(.switch).controlSize(.small).labelsHidden()
                        .accessibilityLabel(t("Tap the desk to control Mochi", "Mit Tippen auf den Tisch Mochi steuern"))
                }
            }
            if center.config.enabled {
                SettingsGroup(title: t("Your desk", "Dein Tisch")) {
                    VStack(alignment: .leading, spacing: 16) {
                        DeskMap(center: center).frame(maxWidth: .infinity).padding(.top, 14)
                        calibrationBar.padding(.bottom, 12)
                    }
                }
                if center.config.calibrated, center.calibration == nil {
                    SettingsGroup(title: t("What a tap does", "Was ein Tipp macht")) {
                        ForEach(Array(DeskZone.allCases.enumerated()), id: \.element) { index, zone in
                            ZoneActionRow(zone: zone, action: center.config.action(for: zone), routines: routines.routines,
                                          divider: index < DeskZone.allCases.count - 1) { center.setAction($0, for: zone) }
                        }
                    }
                }
            }
        }
    }

    private var statusLine: String? {
        switch center.state {
        case .off: return nil
        case .listening: return center.config.calibrated || center.calibration != nil ? nil
            : t("Calibrate once so Mochi learns how your desk sounds.", "Kalibriere einmal, damit Mochi lernt, wie dein Tisch klingt.")
        case .pausedForDictation: return t("Paused while you dictate.", "Pausiert, solange du diktierst.")
        case .pausedForOtherMicrophone(let name): return Self.otherMicrophoneLine(name)
        case .blocked(let why): return why
        }
    }

    static func otherMicrophoneLine(_ name: String) -> String {
        t("Paused while “\(name)” is the microphone; resumes by itself.",
          "Pausiert, solange „\(name)“ das Mikrofon ist; geht von selbst weiter.")
    }

    /// Below the desk: the calibration's progress while it runs, otherwise how well the desk is known.
    @ViewBuilder private var calibrationBar: some View {
        if let run = center.calibration {
            VStack(alignment: .leading, spacing: 10) {
                if let zone = run.zone {
                    HStack(alignment: .firstTextBaseline) {
                        Text(zone.whereToTap).font(.system(size: 13.5, weight: .medium))
                        Spacer(minLength: 12)
                        Text(t("\(run.count(zone)) of \(DeskTapCalibration.tapsPerZone)", "\(run.count(zone)) von \(DeskTapCalibration.tapsPerZone)"))
                            .font(.system(size: 13, weight: .semibold).monospacedDigit()).foregroundStyle(Desk.accent)
                    }
                }
                ProgressView(value: Double(run.total), total: Double(DeskTapCalibration.needed)).tint(Desk.accent)
                HStack(spacing: 8) {
                    Text(run.issue ?? t("Tap naturally and a little apart each time, not always on the very same spot.",
                                        "Tipp ganz normal und jedes Mal ein bisschen versetzt, nicht immer auf denselben Punkt."))
                        .font(.system(size: 12)).foregroundStyle(run.issue == nil ? Desk.faint : Desk.warning)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 8)
                    Button(t("Undo tap", "Tipp zurück")) { center.undoLastTap() }.buttonStyle(.pill).disabled(run.samples.isEmpty)
                    Button(t("Cancel", "Abbrechen")) { center.cancelCalibration() }.buttonStyle(.pill)
                }
            }
        } else if center.config.calibrated {
            HStack(spacing: 10) {
                if let accuracy = center.config.accuracy {
                    let percent = Int((accuracy * 100).rounded())
                    Label(t("Recognises \(percent) % of your taps", "Erkennt \(percent) % deiner Tipps"),
                          systemImage: accuracy >= 0.8 ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .font(.system(size: 12.5, weight: .medium)).foregroundStyle(accuracy >= 0.8 ? Desk.success : Desk.warning)
                    if accuracy < 0.8 {
                        Text(t("Tap closer to the MacBook and calibrate again.", "Tipp näher am MacBook und kalibriere neu."))
                            .font(.system(size: 12)).foregroundStyle(Desk.faint)
                    }
                }
                Spacer(minLength: 8)
                Button(t("Calibrate again", "Neu kalibrieren")) { center.beginCalibration() }.buttonStyle(.pill)
            }
        } else {
            HStack(spacing: 12) {
                Text(t("Mochi first learns how your desk sounds: ten taps on each of the four spots, about a minute.",
                       "Zuerst lernt Mochi, wie dein Tisch klingt: zehn Tipps auf jede der vier Stellen, etwa eine Minute."))
                    .font(.system(size: 12.5)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Button(t("Calibrate", "Kalibrieren")) { center.beginCalibration() }.buttonStyle(.primaryPill)
            }
        }
    }
}

/// The desk seen from above: the MacBook in the middle, a zone at each corner beside it. During the calibration the
/// zone to tap glows; afterwards a recognised tap lights its zone up for a moment.
private struct DeskMap: View {
    @ObservedObject var center: DeskTapCenter
    @State private var flash: DeskZone?

    var body: some View {
        HStack(spacing: 18) {
            VStack(spacing: 14) { tile(.leftTop); tile(.leftBottom) }
            MacBookTop().frame(width: 190, height: 150)
            VStack(spacing: 14) { tile(.rightTop); tile(.rightBottom) }
        }
        .onChange(of: center.lastHit?.at) { _, _ in
            guard let hit = center.lastHit else { return }
            withAnimation(.easeOut(duration: 0.12)) { flash = hit.zone }
            Task {
                try? await Task.sleep(for: .milliseconds(450))
                if center.lastHit?.zone == hit.zone { withAnimation(.easeOut(duration: 0.35)) { flash = nil } }
            }
        }
    }

    private func tile(_ zone: DeskZone) -> some View {
        let run = center.calibration
        let target = run?.zone == zone
        let done = run.map { $0.count(zone) >= DeskTapCalibration.tapsPerZone } ?? false
        let lit = flash == zone
        let action = center.config.action(for: zone)
        return VStack(alignment: .leading, spacing: 6) {
            Text(zone.title).font(.system(size: 12, weight: .semibold)).foregroundStyle(target || lit ? Desk.text : Desk.dim)
            Spacer(minLength: 0)
            if let run {
                HStack(spacing: 3) {
                    ForEach(0..<DeskTapCalibration.tapsPerZone, id: \.self) { index in
                        Circle().fill(index < run.count(zone) ? Desk.accent : Desk.edge).frame(width: 5, height: 5)
                    }
                }
                .overlay(alignment: .trailing) {
                    if done { Image(systemName: "checkmark").font(.system(size: 9, weight: .bold)).foregroundStyle(Desk.success).offset(x: 14) }
                }
            } else if center.config.calibrated {
                Label(action.isSet ? action.kind.short : t("Nothing", "Nichts"), systemImage: action.isSet ? action.kind.symbol : "circle.dashed")
                    .font(.system(size: 11.5)).foregroundStyle(action.isSet ? Desk.text : Desk.faint).lineLimit(2)
            }
        }
        .padding(12).frame(width: 150, height: 68, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(lit ? Desk.accent.opacity(0.28) : target ? Desk.accent.opacity(0.12) : Desk.canvas.opacity(0.55)))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(target || lit ? Desk.accent : Desk.edge, style: StrokeStyle(lineWidth: target || lit ? 1.5 : 1, dash: target || lit ? [] : [4, 4]))
        }
        .scaleEffect(lit ? 1.04 : 1)
        .accessibilityElement(children: .combine)
    }
}

/// A MacBook from above, drawn with a few shapes: display hinge at the top, keyboard, trackpad.
private struct MacBookTop: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color(white: 0.20))
                    .overlay { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color(white: 0.32)) }
                // The display folded back: a dark strip along the far edge.
                RoundedRectangle(cornerRadius: 3).fill(Color(white: 0.10)).frame(width: w * 0.92, height: 7).offset(y: -3)
                VStack(spacing: h * 0.06) {
                    VStack(spacing: 3) {
                        ForEach(0..<5, id: \.self) { row in
                            HStack(spacing: 3) {
                                ForEach(0..<12, id: \.self) { _ in RoundedRectangle(cornerRadius: 1.5).fill(Color(white: 0.13)) }
                            }.frame(height: (h * 0.42 - 12) / 5).padding(.horizontal, row == 4 ? w * 0.12 : 0)
                        }
                    }.padding(.horizontal, w * 0.07)
                    RoundedRectangle(cornerRadius: 5).fill(Color(white: 0.17))
                        .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(Color(white: 0.27)) }
                        .frame(width: w * 0.42, height: h * 0.30)
                }.padding(.top, h * 0.13)
            }
        }
        .accessibilityHidden(true)
    }
}

/// One zone: what a tap does, and for a routine, app, website or shortcut which one.
private struct ZoneActionRow: View {
    let zone: DeskZone
    let action: DeskTapAction
    let routines: [Routine]
    var divider = true
    let change: (DeskTapAction) -> Void
    @State private var text = ""
    /// Screen Recording for "Show the screen", checked again whenever the app comes back to the front.
    @State private var screenAllowed = DeskTapCenter.screenAccess()

    var body: some View {
        SettingsRow(title: zone.title, detail: detail, divider: divider) {
            HStack(spacing: 8) {
                valueControl
                PillMenu(title: action.kind.title, options: DeskTapAction.Kind.allCases.map { ($0.rawValue, $0.title) }, current: action.kind.rawValue) { picked in
                    guard let kind = DeskTapAction.Kind(rawValue: picked), kind != action.kind else { return }
                    change(DeskTapAction(kind: kind, value: nil))
                    text = ""
                    if kind == .app { chooseApp() }
                }
            }
        }
        .onAppear { text = action.value ?? "" }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            screenAllowed = DeskTapCenter.screenAccess()
        }
    }

    private var detail: String? {
        switch action.kind {
        case .dictate: return t("Opens Mochi and starts dictation; tap again to stop.", "Holt Mochi nach vorn und startet das Diktat; nochmal tippen beendet es.")
        case .look:
            return screenAllowed ? t("Puts a screenshot of what you see into Mochi's message field.", "Legt ein Bildschirmfoto von dem, was du siehst, in Mochis Nachrichtenfeld.")
                : t("Mochi may not see your screen yet. Allow it in System Settings.", "Mochi darf deinen Bildschirm noch nicht sehen. Erlaube es in den Systemeinstellungen.")
        case .whiteboard: return t("Beside Mochi's chat.", "Neben Mochis Chat.")
        case .routine where action.value != nil:
            guard let routine = routines.first(where: { $0.id == action.value }) else {
                return t("This routine no longer exists. Choose another one.", "Diese Routine gibt es nicht mehr. Wähle eine andere.")
            }
            return routine.awake ? nil : t("This routine is paused and does not start.", "Diese Routine ist pausiert und startet nicht.")
        case .app where action.value != nil: return URL(fileURLWithPath: action.value!).deletingPathExtension().lastPathComponent
        default: return nil
        }
    }

    @ViewBuilder private var valueControl: some View {
        switch action.kind {
        case .routine:
            if routines.isEmpty {
                Text(t("No routines yet", "Noch keine Routinen")).font(.system(size: 12)).foregroundStyle(Desk.faint)
            } else {
                PillMenu(title: routineName(action.value) ?? t("Choose …", "Auswählen …"),
                         options: routines.map { ($0.id, $0.shortTitle) }, current: action.value ?? "") {
                    change(DeskTapAction(kind: .routine, value: $0))
                }
            }
        case .app:
            Button(action.value == nil ? t("Choose app …", "App wählen …") : t("Change …", "Ändern …")) { chooseApp() }.buttonStyle(.pill)
        case .look where !screenAllowed:
            Button(t("Allow …", "Erlauben …")) { DeskTapCenter.askScreenAccess() }.buttonStyle(.pill)
                .help(t("Opens System Settings › Privacy & Security › Screen & System Audio Recording",
                        "Öffnet Systemeinstellungen › Datenschutz & Sicherheit › Bildschirm- & Systemaudioaufnahme"))
        case .website, .shortcut:
            TextField(action.kind == .website ? "example.com" : t("Shortcut name", "Name des Kurzbefehls"), text: $text)
                .textFieldStyle(.plain).font(.system(size: 13)).padding(.horizontal, 10).frame(width: 170, height: 30).field(8)
                .onSubmit(commit)
                .onChange(of: text) { _, _ in commit() }
        default: EmptyView()
        }
    }

    private func commit() {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard clean != (action.value ?? "") else { return }
        change(DeskTapAction(kind: action.kind, value: clean.isEmpty ? nil : clean))
    }

    private func chooseApp() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.canChooseDirectories = false
        guard panel.runModal() == .OK, let app = panel.url else { return }
        change(DeskTapAction(kind: .app, value: app.path))
    }

    private func routineName(_ id: String?) -> String? {
        routines.first { $0.id == id }.map(\.shortTitle)
    }
}

extension Routine {
    /// The first line of its task, short: how menus, notices and "Running tasks" name a routine.
    var shortTitle: String {
        let line = task.split(separator: "\n").first.map(String.init) ?? id
        return line.count > 32 ? String(line.prefix(31)) + "…" : line
    }
}
