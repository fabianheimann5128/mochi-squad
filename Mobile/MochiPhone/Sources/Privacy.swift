import MochiLink
import SwiftUI

/// The app's privacy policy, in the app itself: readable before pairing, without a network, in both languages.
/// The same text is in Mobile/PRIVACY.md for the website and App Store Connect.
struct PrivacyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ForEach(Array(PrivacyText.sections.enumerated()), id: \.offset) { _, section in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(section.title).font(.headline).accessibilityAddTraits(.isHeader)
                        Text(section.body).font(.subheadline).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                    }
                }
                Link(t("Legal notice and contact: mochi-squad.com", "Impressum und Kontakt: mochi-squad.com"),
                     destination: URL(string: t("https://mochi-squad.com/impressum.html", "https://mochi-squad.com/de/impressum.html"))!)
                    .font(.subheadline.weight(.medium))
                Text(t("As of 10 December 2026", "Stand: 10. Dezember 2026")).font(.footnote).foregroundStyle(Desk.faint)
            }
            .padding(20).frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Desk.canvas)
        .navigationTitle(t("Privacy", "Datenschutz")).inlineTitle()
        .accessibilityIdentifier("privacy-view")
    }
}

enum PrivacyText {
    static var sections: [(title: String, body: String)] {
        [
            (t("In short", "Kurz gesagt"),
             t("Mochi for iPhone talks only to your own Mac. The developer of Mochi Squad runs no server and receives none of your data: no account, no analytics, no advertising, no tracking.",
               "Mochi fürs iPhone spricht nur mit deinem eigenen Mac. Der Entwickler von Mochi Squad betreibt keinen Server und erhält keine deiner Daten: kein Konto, keine Analyse, keine Werbung, kein Tracking.")),
            (t("Your messages and the AI provider", "Deine Nachrichten und der KI-Anbieter"),
             t("What you write or dictate here, the photos, scans and files you attach, the routines you start or save and your answers to questions go to Mochi Squad on your Mac. The Mac keeps attachments in your squad's folder and hands your message, with the names of the attached files, to the AI program you set up on the Mac (Claude Code by Anthropic or Codex by OpenAI). That provider receives the text, and the content of an attachment once the program opens it, including personal details in them, and processes it under its own terms and privacy policy; the answer comes back here. Mochi asks before your first message. You can withdraw this any time in Settings (the gear at the top right) › Privacy › “Send to the AI program on my Mac”. Then nothing new goes out: no messages, attachments or routines, and messages still on their way stay on this iPhone. Only your answers to questions already waiting still reach your Mac.",
               "Was du hier schreibst oder diktierst, die Fotos, Scans und Dateien, die du anhängst, die Routinen, die du startest oder speicherst, und deine Antworten auf Fragen gehen an Mochi Squad auf deinem Mac. Der Mac legt Anhänge im Ordner deines Squads ab und übergibt deine Nachricht mit den Namen der angehängten Dateien an das KI-Programm, das du auf dem Mac eingerichtet hast (Claude Code von Anthropic oder Codex von OpenAI). Dieser Anbieter erhält den Text und, sobald das Programm einen Anhang öffnet, auch dessen Inhalt, einschließlich persönlicher Angaben darin, und verarbeitet ihn nach seinen eigenen Bedingungen und seiner Datenschutzerklärung; die Antwort kommt hierher zurück. Mochi fragt vor deiner ersten Nachricht. Du kannst das jederzeit widerrufen: Einstellungen (Zahnrad oben rechts) › Datenschutz › „An das KI-Programm meines Macs senden“. Dann geht nichts Neues mehr hinaus, weder Nachrichten noch Anhänge noch Routinen, und Nachrichten, die noch unterwegs waren, bleiben auf diesem iPhone. Nur deine Antworten auf bereits wartende Fragen erreichen deinen Mac weiterhin.")),
            (t("How messages travel", "Wie Nachrichten reisen"),
             t("In the same Wi-Fi your iPhone talks to your Mac directly. Elsewhere, messages go through the private iCloud database of your own Apple account (CloudKit), if the Mac app reads iCloud. Every message, photo and file is encrypted end to end with a key that only your Mac and this iPhone have; Apple stores only the encrypted record. A record is deleted once the other device has read it. One the other device never fetches is no longer used after seven days and is deleted at the next clean-up, which runs while Mochi Squad is open on your Mac or iPhone; until then it stays in your iCloud, encrypted.",
               "Im selben WLAN spricht dein iPhone direkt mit deinem Mac. Unterwegs gehen Nachrichten über die private iCloud-Datenbank deines eigenen Apple-Kontos (CloudKit), wenn die Mac-App iCloud liest. Jede Nachricht, jedes Foto und jede Datei ist Ende-zu-Ende verschlüsselt, mit einem Schlüssel, den nur dein Mac und dieses iPhone haben; Apple speichert nur den verschlüsselten Datensatz. Ein Datensatz wird gelöscht, sobald das andere Gerät ihn gelesen hat. Einen, den das andere Gerät nie abholt, verwendet Mochi nach sieben Tagen nicht mehr und löscht ihn bei der nächsten Bereinigung; die läuft, während Mochi Squad auf deinem Mac oder iPhone geöffnet ist. Bis dahin bleibt er verschlüsselt in deiner iCloud.")),
            (t("What stays on this iPhone", "Was auf diesem iPhone bleibt"),
             t("The key of the pairing (in the keychain, on this device only), the latest 300 lines of the conversation, your messages not yet confirmed by the Mac (at most seven days), the squad and the questions waiting, and the widget's state. Also the photos, scans and files you attached, until your Mac has them, and the files you fetched from your Mac (they can hold personal details, such as receipts). All of it is protected by iOS until the first unlock and belongs to one pairing. “Disconnect” or deleting the app removes it.",
               "Der Schlüssel der Kopplung (im Schlüsselbund, nur auf diesem Gerät), die letzten 300 Zeilen des Gesprächs, deine vom Mac noch nicht bestätigten Nachrichten (höchstens sieben Tage), das Squad und die wartenden Fragen sowie der Stand des Widgets. Dazu die Fotos, Scans und Dateien, die du angehängt hast, bis dein Mac sie hat, und die Dateien, die du von deinem Mac geholt hast (sie können persönliche Angaben enthalten, etwa Belege). Alles ist von iOS bis zur ersten Entsperrung geschützt und gehört zu genau einer Kopplung. „Trennen“ oder das Löschen der App entfernt es.")),
            (t("Dictation, notifications, widget", "Diktat, Mitteilungen, Widget"),
             t("Speech is turned into text on this iPhone only; no audio leaves it. Notifications, the widget and the Live Activity can show names of your agents and squad, the number of questions and the start of an answer on the lock screen, depending on your iOS settings. You can turn the Live Activity off in Settings › On this iPhone, and notification previews in the iOS settings.",
               "Sprache wird nur auf diesem iPhone in Text umgewandelt; kein Audio verlässt es. Mitteilungen, Widget und Live-Aktivität können je nach iOS-Einstellung Namen deiner Agenten und deines Squads, die Zahl der Fragen und den Anfang einer Antwort auf dem Sperrbildschirm zeigen. Die Live-Aktivität schaltest du unter Einstellungen › Auf diesem iPhone aus, die Vorschau von Mitteilungen in den iOS-Einstellungen.")),
            (t("Your rights", "Deine Rechte"),
             t("Your data is on your own devices, in your iCloud and with the AI provider you chose. You can delete it there at any time. For data at Apple or the AI provider, their privacy policies and your rights against them apply (GDPR Art. 15–21). Questions: see the legal notice below.",
               "Deine Daten liegen auf deinen eigenen Geräten, in deiner iCloud und beim KI-Anbieter, den du gewählt hast. Dort kannst du sie jederzeit löschen. Für Daten bei Apple oder beim KI-Anbieter gelten deren Datenschutzerklärungen und deine Rechte ihnen gegenüber (DSGVO Art. 15–21). Fragen: siehe Impressum unten.")),
        ]
    }
}

/// Asked once before the first real message, routine or answer: where the text goes on the Mac.
struct ConsentSheet: View {
    @EnvironmentObject private var store: PhoneStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Image(systemName: "arrow.triangle.branch").font(.system(size: 34)).foregroundStyle(Desk.accent).accessibilityHidden(true)
                    Text(t("Your messages go to your Mac's AI program", "Deine Nachrichten gehen an das KI-Programm deines Macs"))
                        .font(.title3.weight(.bold))
                    Text(t("Mochi sends what you write or dictate, the photos, scans and files you attach, and the routines you start or save to Mochi Squad on your Mac. The Mac hands them to the AI program set up there, Claude Code (Anthropic) or Codex (OpenAI). That provider receives the text and the content of attachments the program opens, including personal details in them, and processes it under its own terms.",
                           "Mochi schickt, was du schreibst oder diktierst, die Fotos, Scans und Dateien, die du anhängst, und die Routinen, die du startest oder speicherst, an Mochi Squad auf deinem Mac. Der Mac gibt sie an das dort eingerichtete KI-Programm weiter, Claude Code (Anthropic) oder Codex (OpenAI). Dieser Anbieter erhält den Text und den Inhalt der Anhänge, die das Programm öffnet, einschließlich persönlicher Angaben darin, und verarbeitet sie nach seinen eigenen Bedingungen."))
                        .font(.body).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                    Text(t("Mochi Squad itself has no server and receives nothing. You can withdraw this any time in Settings (the gear at the top right) › Privacy.",
                           "Mochi Squad selbst hat keinen Server und erhält nichts. Du kannst das jederzeit widerrufen: Einstellungen (Zahnrad oben rechts) › Datenschutz."))
                        .font(.subheadline).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                    NavigationLink(t("Read the privacy policy", "Datenschutzerklärung lesen")) { PrivacyView() }.font(.subheadline.weight(.medium))
                    Button {
                        store.setConsent(true)
                        dismiss()
                    } label: { Text(t("Agree", "Einverstanden")).frame(maxWidth: .infinity) }
                        .buttonStyle(PrimaryButton()).padding(.top, 8).accessibilityIdentifier("consent-agree")
                    Button(t("Not now", "Jetzt nicht")) { dismiss() }.frame(maxWidth: .infinity).foregroundStyle(Desk.dim)
                }
                .padding(24)
            }
            .background(Desk.canvas)
        }
        .presentationDetents([.large])
    }
}
