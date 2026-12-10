import AppKit
import CoreImage
import SwiftUI

/// Settings section: reach the coordinator from the phone, with the Mochi app on the iPhone, Telegram or WhatsApp.
struct MessengerSection: View {
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var hub: MessengerHub
    @State private var setup: Channel?

    enum Channel: String, Identifiable { case iphone, telegram, whatsapp; var id: String { rawValue } }

    var body: some View {
        SettingsGroup(footer: t("Write to your Mochi from your phone; the answers come back there.",
                                "Schreib deinem Mochi vom Handy aus; die Antworten kommen dort an.")) {
            PhoneRow(link: hub.phone) { setup = .iphone }
            Rectangle().fill(Desk.rule).frame(height: 1)
            Row(title: "Telegram", mark: .telegram, link: hub.telegram) { setup = .telegram }
            Rectangle().fill(Desk.rule).frame(height: 1)
            WhatsAppRow(link: hub.whatsapp) { setup = .whatsapp }
            if settings.messengers.telegram != nil || settings.messengers.whatsapp != nil || settings.messengers.phone != nil, settings.projects.count > 1 {
                Rectangle().fill(Desk.rule).frame(height: 1)
                SettingsRow(title: t("Squad chat of", "Squad-Chat von"), divider: false) {
                    Picker("", selection: Binding(get: { settings.messengerProject?.path ?? "" }, set: { settings.messengers.project = $0 })) {
                        ForEach(settings.projects, id: \.path) { Text($0.lastPathComponent).tag($0.path) }
                    }.labelsHidden().fixedSize()
                }
            }
        }
        .sheet(item: $setup) { channel in
            Group {
                switch channel {
                case .iphone: PhoneSetup(link: hub.phone)
                case .telegram: TelegramSetup(link: hub.telegram)
                case .whatsapp: WhatsAppSetup(link: hub.whatsapp)
                }
            }.dialogStyle()
                // The setup opens on top of the settings, which have the same colour: a fine line sets it apart.
                .overlay { RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Desk.edge).allowsHitTesting(false) }
        }
    }

    private struct Row: View {
        let title: String
        let mark: BrandMark.Kind
        @ObservedObject var link: TelegramLink
        let open: () -> Void
        var body: some View {
            channelRow(title: title, mark: mark, ready: link.paired && link.state == .ready,
                       detail: link.paired ? (link.state == .ready ? t("connected with \(link.config?.userName ?? "your account")", "verbunden mit \(link.config?.userName ?? "deinem Konto")")
                                                                   : t("not connected right now", "gerade nicht verbunden"))
                                           : (link.config == nil ? t("not set up", "nicht eingerichtet") : t("bot saved, account not linked yet", "Bot gespeichert, Konto noch nicht verknüpft")),
                       action: link.config == nil ? t("Set up", "Einrichten") : t("Manage", "Verwalten"), open: open)
        }
    }

    private struct PhoneRow: View {
        @ObservedObject var link: PhoneLink
        let open: () -> Void
        var body: some View {
            let (ready, detail): (Bool, String) = {
                switch link.state {
                case .off: return (false, t("not set up", "nicht eingerichtet"))
                case .waiting: return (false, t("waiting for the code to be scanned", "wartet darauf, dass der Code gescannt wird"))
                case .paired(let device, let direct):
                    return (true, t("connected with \(device)", "verbunden mit \(device)") + (direct ? t(" · same Wi-Fi", " · im selben WLAN") : ""))
                }
            }()
            return channelRow(title: t("Mochi app for iPhone", "Mochi-App fürs iPhone"), mark: .iphone, ready: ready, detail: detail,
                              action: link.config == nil ? t("Set up", "Einrichten") : t("Manage", "Verwalten"), open: open)
        }
    }

    private struct WhatsAppRow: View {
        @ObservedObject var link: WhatsAppLink
        let open: () -> Void
        var body: some View {
            let detail: String = {
                switch link.state {
                case .open(let number): return t("connected with +\(number)", "verbunden mit +\(number)")
                case .installing: return t("is being installed …", "wird installiert …")
                case .connecting, .code: return t("connecting …", "verbindet …")
                default: return link.linked ? t("not connected right now", "gerade nicht verbunden") : t("not set up", "nicht eingerichtet")
                }
            }()
            var ready = false
            if case .open = link.state { ready = true }
            return channelRow(title: "WhatsApp", mark: .whatsapp, ready: ready, detail: detail,
                              action: link.linked ? t("Manage", "Verwalten") : t("Set up", "Einrichten"), open: open)
        }
    }
}

@MainActor private func channelRow(title: String, mark: BrandMark.Kind, ready: Bool, detail: String, action: String, open: @escaping () -> Void) -> some View {
    HStack(spacing: 12) {
        BrandMark(kind: mark, ready: ready, size: 28)
        VStack(alignment: .leading, spacing: 1) {
            Text(title).font(.system(size: 13.5, weight: .medium))
            Text(detail).font(.system(size: 12)).foregroundStyle(Desk.dim).lineLimit(1)
        }
        Spacer()
        Button(action, action: open).buttonStyle(.pill)
    }.frame(height: 56)
}

/// A QR code drawn from text, white on the dark dialog with a light quiet zone so phones read it reliably.
struct QRCode: View {
    let text: String
    var body: some View {
        if let image = Self.image(text) {
            Image(nsImage: image).interpolation(.none).resizable().frame(width: 196, height: 196)
                .padding(10).background(Color.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .accessibilityLabel(t("QR code", "QR-Code"))
        }
    }

    static func image(_ text: String) -> NSImage? {
        guard let filter = CIFilter(name: "CIQRCodeGenerator") else { return nil }
        filter.setValue(Data(text.utf8), forKey: "inputMessage")
        filter.setValue("M", forKey: "inputCorrectionLevel")
        guard let output = filter.outputImage?.transformed(by: CGAffineTransform(scaleX: 8, y: 8)) else { return nil }
        let rep = NSCIImageRep(ciImage: output)
        let image = NSImage(size: rep.size)
        image.addRepresentation(rep)
        return image
    }
}

/// Numbered step of a setup dialog.
@MainActor private func step(_ number: Int, _ text: String) -> some View {
    HStack(alignment: .firstTextBaseline, spacing: 10) {
        Text("\(number)").font(.system(size: 12, weight: .semibold).monospacedDigit()).foregroundStyle(Desk.onPrimary)
            .frame(width: 20, height: 20).background(Desk.primary, in: Circle())
        Text(text).font(.system(size: 13.5)).fixedSize(horizontal: false, vertical: true)
    }
}

/// Telegram: create a bot, paste its token, press Start on the phone, confirm the account.
struct TelegramSetup: View {
    @ObservedObject var link: TelegramLink
    @Environment(\.dismiss) private var dismiss
    @State private var pasted = ""
    @State private var confirmRemove = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Telegram").font(.system(size: 20, weight: .semibold))
                Spacer()
                Button(t("Done", "Fertig")) { dismiss() }.buttonStyle(.primaryPill).keyboardShortcut(.defaultAction)
            }
            if link.config == nil { token } else if !link.paired { pair } else { connected }
            if case .failed(let reason) = link.state {
                Label(reason, systemImage: "exclamationmark.triangle.fill").font(.system(size: 12.5)).foregroundStyle(Desk.warning)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(22).frame(width: 460)
        .onAppear { if link.config != nil, !link.paired, link.pairing == nil { link.beginPairing() } }
        .onChange(of: link.config) { _, config in if config != nil, config?.userID == nil, link.pairing == nil { link.beginPairing() } }
    }

    private var token: some View {
        VStack(alignment: .leading, spacing: 12) {
            step(1, t("Open @BotFather in Telegram and send /newbot. Pick any name for your bot.", "Öffne @BotFather in Telegram und sende /newbot. Gib deinem Bot einen beliebigen Namen."))
            Button { NSWorkspace.shared.open(URL(string: "https://t.me/BotFather")!) } label: { Label(t("Open BotFather", "BotFather öffnen"), systemImage: "arrow.up.right") }
                .buttonStyle(.pill).padding(.leading, 30)
            step(2, t("BotFather answers with a token. Paste it here; the whole reply works too.", "BotFather antwortet mit einem Zugangsschlüssel (Token). Füge ihn hier ein; die ganze Antwort geht auch."))
            HStack(spacing: 8) {
                SecureField(t("Bot token", "Zugangsschlüssel des Bots"), text: $pasted).textFieldStyle(.plain).padding(.horizontal, 12).frame(height: 34).field(8).onSubmit(connect)
                Button(link.state == .connecting ? t("Checking …", "Prüfe …") : t("Connect", "Verbinden"), action: connect).buttonStyle(.primaryPill)
                    .disabled(TelegramLink.token(in: pasted) == nil || link.state == .connecting)
            }.padding(.leading, 30)
            Text(t("The token stays in your Mac's keychain. Mochi Squad asks Telegram for new messages itself; no server is involved.",
                   "Der Zugangsschlüssel bleibt im Schlüsselbund deines Macs. Mochi Squad fragt Telegram selbst nach neuen Nachrichten; ein Server ist nicht beteiligt."))
                .explanation(12)
        }
    }

    private var pair: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let candidate = link.candidate {
                Text(t("Is this your Telegram account?", "Ist das dein Telegram-Konto?")).font(.system(size: 15, weight: .semibold))
                HStack(spacing: 10) {
                    Image(systemName: "person.crop.circle.fill").font(.system(size: 26)).foregroundStyle(Desk.dim)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(candidate.name.isEmpty ? t("No name", "Ohne Namen") : candidate.name).font(.system(size: 14, weight: .medium))
                        if !candidate.username.isEmpty { Text("@" + candidate.username).font(.system(size: 12.5)).foregroundStyle(Desk.dim) }
                    }
                }.padding(12).frame(maxWidth: .infinity, alignment: .leading).field(12)
                Text(t("Only this account will be able to write to your Mochi.", "Nur dieses Konto kann deinem Mochi danach schreiben."))
                    .font(.system(size: 12.5)).foregroundStyle(Desk.dim)
                HStack {
                    Button(t("Yes, link it", "Ja, verknüpfen")) { link.confirmCandidate() }.buttonStyle(.primaryPill)
                    Button(t("No", "Nein")) { link.rejectCandidate(); link.beginPairing() }.buttonStyle(.pill)
                }
            } else if let pairing = link.pairing {
                step(1, t("Scan the code with your phone, or open the link on this Mac.", "Scanne den Code mit dem Handy oder öffne den Link auf diesem Mac."))
                HStack(alignment: .center, spacing: 16) {
                    QRCode(text: pairing.link.absoluteString)
                    VStack(alignment: .leading, spacing: 10) {
                        Button { NSWorkspace.shared.open(pairing.link) } label: { Label("@" + (link.config?.bot ?? ""), systemImage: "arrow.up.right") }.buttonStyle(.pill)
                        TimelineView(.periodic(from: .now, by: 20)) { moment in
                            if pairing.expires > moment.date {
                                Text(t("The link is valid for 15 minutes.", "Der Link gilt 15 Minuten.")).font(.system(size: 12)).foregroundStyle(Desk.dim)
                            } else {
                                Button(t("Expired: new link", "Abgelaufen: neuer Link")) { link.beginPairing() }.buttonStyle(.pill)
                            }
                        }
                    }
                }.padding(.leading, 30)
                step(2, t("Press “Start” in the chat with your bot. This window then shows your account.", "Drücke im Chat mit deinem Bot auf „Start“. Dieses Fenster zeigt dann dein Konto."))
            }
            remove
        }
    }

    private var connected: some View {
        VStack(alignment: .leading, spacing: 12) {
            if link.state == .ready {
                Label(t("Connected with \(link.config?.userName ?? "your account") through @\(link.config?.bot ?? "")",
                        "Verbunden mit \(link.config?.userName ?? "deinem Konto") über @\(link.config?.bot ?? "")"), systemImage: "checkmark.circle.fill")
                    .font(.system(size: 13.5)).foregroundStyle(Desk.success)
            } else {
                Label(t("Linked with \(link.config?.userName ?? "your account"), but not connected right now.",
                        "Verknüpft mit \(link.config?.userName ?? "deinem Konto"), aber gerade nicht verbunden."), systemImage: "wifi.exclamationmark")
                    .font(.system(size: 13.5)).foregroundStyle(Desk.warning)
                Button(t("Connect again", "Neu verbinden")) { link.reconnect() }.buttonStyle(.primaryPill)
            }
            Text(t("Write to your bot in Telegram. Only your account is answered; messages from anyone else are ignored.",
                   "Schreib deinem Bot in Telegram. Nur dein Konto bekommt Antworten; Nachrichten von anderen werden ignoriert."))
                .explanation()
            remove
        }
    }

    private var remove: some View {
        Button(t("Remove Telegram", "Telegram entfernen")) { confirmRemove = true }.buttonStyle(.pill)
            .confirmationDialog(t("Remove Telegram?", "Telegram entfernen?"), isPresented: $confirmRemove) {
                Button(t("Remove", "Entfernen"), role: .destructive) { link.disconnect() }
                Button(t("Cancel", "Abbrechen"), role: .cancel) {}
            } message: { Text(t("The token is deleted from the keychain. Your bot itself stays at Telegram; you can delete it in BotFather.",
                                "Der Zugangsschlüssel wird aus dem Schlüsselbund gelöscht. Dein Bot selbst bleibt bei Telegram; du kannst ihn in BotFather löschen.")) }
    }

    private func connect() {
        guard let token = TelegramLink.token(in: pasted) else { return }
        pasted = ""
        link.connect(token: token)
    }
}

/// WhatsApp: link this Mac as a device by scanning a code, then use the "Message yourself" chat.
struct WhatsAppSetup: View {
    @ObservedObject var link: WhatsAppLink
    @Environment(\.dismiss) private var dismiss
    @State private var confirmRemove = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("WhatsApp").font(.system(size: 20, weight: .semibold))
                Spacer()
                Button(t("Done", "Fertig")) { if !link.linked { link.cancel() }; dismiss() }.buttonStyle(.primaryPill).keyboardShortcut(.defaultAction)
            }
            content
            Label(t("WhatsApp offers no official way to do this for private accounts.\n\nMochi Squad connects like WhatsApp Web through an unofficial library; WhatsApp does not allow that in its terms, and there is a small risk that it blocks a number for it.",
                    "WhatsApp bietet dafür keinen offiziellen Weg für private Konten.\n\nMochi Squad verbindet sich wie WhatsApp Web über eine inoffizielle Bibliothek; WhatsApp erlaubt das in seinen Bedingungen nicht, und es besteht ein kleines Risiko, dass eine Nummer dafür gesperrt wird."),
                  systemImage: "exclamationmark.triangle").explanation(12)
        }
        .padding(22).frame(width: 460)
    }

    @ViewBuilder private var content: some View {
        switch link.state {
        case .off:
            VStack(alignment: .leading, spacing: 12) {
                Text(t("You chat with your Mochi in WhatsApp's “Message yourself” chat. All your other chats stay outside Mochi Squad: they are neither read nor stored.",
                       "Du schreibst mit deinem Mochi im WhatsApp-Chat „Nachricht an mich selbst“. Alle anderen Chats bleiben außerhalb von Mochi Squad: Sie werden weder gelesen noch gespeichert."))
                    .font(.system(size: 13.5)).fixedSize(horizontal: false, vertical: true)
                Button(link.linked ? t("Reconnect", "Neu verbinden") : t("Connect WhatsApp", "WhatsApp verbinden")) { link.connect() }.buttonStyle(.primaryPill)
                if link.linked { remove }
            }
        case .needsNode:
            VStack(alignment: .leading, spacing: 12) {
                Text(t("For WhatsApp, this Mac needs a free extra program called Node.js. Download the installer for macOS on nodejs.org, install it like any other app, then click “Check again”.",
                       "Für WhatsApp braucht dieser Mac ein kostenloses Zusatzprogramm namens Node.js. Lade auf nodejs.org das Installationsprogramm für macOS, installiere es wie jede andere App und klick dann auf „Erneut prüfen“."))
                    .font(.system(size: 13.5)).fixedSize(horizontal: false, vertical: true)
                HStack {
                    Button { NSWorkspace.shared.open(URL(string: "https://nodejs.org/en/download")!) } label: { Label("nodejs.org", systemImage: "arrow.up.right") }.buttonStyle(.pill)
                    Button(t("Check again", "Erneut prüfen")) { link.connect() }.buttonStyle(.primaryPill)
                }
            }
        case .installing:
            progress(t("Downloading the WhatsApp library once …", "Lade die WhatsApp-Bibliothek einmalig …"))
        case .connecting:
            progress(t("Connecting to WhatsApp …", "Verbinde mit WhatsApp …"))
        case .code(let code):
            VStack(alignment: .leading, spacing: 12) {
                step(1, t("On your phone, open WhatsApp › Settings › Linked devices › Link a device.", "Öffne auf dem Handy WhatsApp › Einstellungen › Verknüpfte Geräte › Gerät hinzufügen."))
                step(2, t("Scan this code. It renews itself about every minute.", "Scanne diesen Code. Er erneuert sich etwa jede Minute."))
                QRCode(text: code).padding(.leading, 30)
            }
        case .open(let number):
            VStack(alignment: .leading, spacing: 12) {
                Label(t("Connected with +\(number)", "Verbunden mit +\(number)"), systemImage: "checkmark.circle.fill").font(.system(size: 13.5)).foregroundStyle(Desk.success)
                Text(t("Open the “Message yourself” chat in WhatsApp (your own number at the top of the chat list) and write there.",
                       "Öffne in WhatsApp den Chat „Nachricht an mich selbst“ (deine eigene Nummer oben in der Chatliste) und schreib dort."))
                    .explanation()
                remove
            }
        case .failed(let reason):
            VStack(alignment: .leading, spacing: 12) {
                Label(reason, systemImage: "exclamationmark.triangle.fill").font(.system(size: 12.5)).foregroundStyle(Desk.warning).fixedSize(horizontal: false, vertical: true)
                Button(t("Try again", "Erneut versuchen")) { link.connect() }.buttonStyle(.primaryPill)
                if link.linked { remove }
            }
        }
    }

    private func progress(_ text: String) -> some View {
        HStack(spacing: 10) { ProgressView().controlSize(.small); Text(text).font(.system(size: 13.5)) }.padding(.vertical, 20)
    }

    private var remove: some View {
        Button(t("Unlink WhatsApp", "WhatsApp trennen")) { confirmRemove = true }.buttonStyle(.pill)
            .confirmationDialog(t("Unlink WhatsApp?", "WhatsApp trennen?"), isPresented: $confirmRemove) {
                Button(t("Unlink", "Trennen"), role: .destructive) { link.disconnect() }
                Button(t("Cancel", "Abbrechen"), role: .cancel) {}
            } message: { Text(t("This Mac is removed from your linked devices and the stored session is deleted.",
                                "Dieser Mac wird aus deinen verknüpften Geräten entfernt und die gespeicherte Sitzung gelöscht.")) }
    }
}

/// The Mochi app on the iPhone: show a code, scan it in the app, done. No account and no server of ours.
struct PhoneSetup: View {
    @ObservedObject var link: PhoneLink
    @Environment(\.dismiss) private var dismiss
    @State private var confirmRemove = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(t("Mochi app for iPhone", "Mochi-App fürs iPhone")).font(.system(size: 20, weight: .semibold))
                Spacer()
                Button(t("Done", "Fertig")) { dismiss() }.buttonStyle(.primaryPill).keyboardShortcut(.defaultAction)
            }
            switch link.state {
            case .off:
                Text(t("Chat with your Mochi from your iPhone, see who is working and start routines. The app connects to this Mac with a QR code: no account, no sign-in.",
                       "Schreib vom iPhone aus mit deinem Mochi, sieh, wer gerade arbeitet, und starte Routinen. Die App verbindet sich per QR-Code mit diesem Mac: kein Konto, keine Anmeldung."))
                    .font(.system(size: 13.5)).fixedSize(horizontal: false, vertical: true)
                Label(t("The iPhone app is not in the App Store yet. For now it is built with Xcode from the source code, and it reaches this Mac only in the same Wi-Fi. To write to your Mochi on the go, connect Telegram.",
                        "Die iPhone-App gibt es noch nicht im App Store. Vorerst wird sie mit Xcode aus dem Quellcode gebaut, und sie erreicht diesen Mac nur im selben WLAN. Um deinem Mochi unterwegs zu schreiben, verbinde Telegram."),
                      systemImage: "info.circle").explanation(12)
                Button(t("Show the code", "Code anzeigen")) { link.beginPairing() }.buttonStyle(.primaryPill)
            case .waiting(let url):
                step(1, t("Open the Mochi app on your iPhone (built with Xcode; it is not in the App Store yet).", "Öffne die Mochi-App auf deinem iPhone (mit Xcode gebaut; im App Store gibt es sie noch nicht)."))
                step(2, t("Tap “Connect to Mac” and scan this code.", "Tippe auf „Mit Mac verbinden“ und scanne diesen Code."))
                QRCode(text: url.absoluteString).padding(.leading, 30)
                Button(t("Copy link", "Link kopieren")) {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(url.absoluteString, forType: .string)
                }.buttonStyle(.pill).padding(.leading, 30)
                // The code opens the first connection only: right after it, phone and Mac agree on a new secret (B23).
                Label(t("The code and link open only the first connection: right after it, your iPhone and this Mac agree on a new key, and the code no longer opens anything. Until then, show them only to your iPhone.",
                        "Code und Link öffnen nur die erste Verbindung: Gleich danach vereinbaren dein iPhone und dieser Mac einen neuen Schlüssel, und der Code öffnet nichts mehr. Bis dahin zeig sie nur deinem iPhone."),
                      systemImage: "lock.fill").explanation(12)
                Button(t("Cancel", "Abbrechen")) { link.forget() }.buttonStyle(.pill)
            case .paired(let device, let direct):
                Label(t("Connected with \(device)", "Verbunden mit \(device)"), systemImage: "checkmark.circle.fill")
                    .font(.system(size: 13.5)).foregroundStyle(Desk.success)
                Text(direct ? t("Right now directly through your Wi-Fi.", "Gerade direkt über dein WLAN.")
                     : link.iCloud ? t("Away from your Wi-Fi, messages go through your own iCloud and take a few seconds.",
                                       "Außerhalb deines WLANs gehen Nachrichten über deine eigene iCloud und brauchen ein paar Sekunden.")
                     : t("This build reaches the phone only in the same Wi-Fi.", "Diese Version erreicht das Handy nur im selben WLAN."))
                    .explanation()
                HStack {
                    Button(t("Connect another iPhone", "Anderes iPhone verbinden")) { link.beginPairing() }.buttonStyle(.pill)
                    Button(t("Remove", "Entfernen")) { confirmRemove = true }.buttonStyle(.pill)
                }
            }
            Label(t("Everything is encrypted between your Mac and your iPhone. Mochi Squad has no server; nobody else can read along.",
                    "Alles ist zwischen deinem Mac und deinem iPhone verschlüsselt. Mochi Squad hat keinen Server; niemand sonst kann mitlesen."),
                  systemImage: "checkmark.shield").explanation(12)
        }
        .padding(22).frame(width: 460)
        .confirmationDialog(t("Remove the iPhone?", "iPhone entfernen?"), isPresented: $confirmRemove) {
            Button(t("Remove", "Entfernen"), role: .destructive) { link.forget() }
            Button(t("Cancel", "Abbrechen"), role: .cancel) {}
        } message: { Text(t("The app on the phone loses its connection to this Mac.", "Die App auf dem Handy verliert die Verbindung zu diesem Mac.")) }
    }
}
