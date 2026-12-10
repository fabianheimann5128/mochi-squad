# Mochi for iPhone – Privacy policy / Datenschutzerklärung

This is the source of the privacy policy that the iPhone app shows itself (Settings › Privacy, and on the welcome screen,
`Mobile/MochiPhone/Sources/Privacy.swift`). The same text belongs on the website as its own page for the iPhone app,
linked in App Store Connect (“Privacy Policy URL”). The website's general privacy page describes the website, not the
app. Keep app, this file and the web page in step. As of 10 December 2026.

## English

**In short.** Mochi for iPhone talks only to your own Mac. The developer of Mochi Squad runs no server and receives
none of your data: no account, no analytics, no advertising, no tracking.

**Your messages and the AI provider.** What you write or dictate, the photos, scans and files you attach, the routines you start or save and your answers to questions go to Mochi Squad on your Mac. The Mac keeps attachments in the squad's folder and hands the message, with the names of the attached files, to the AI program you set up on the Mac (Claude Code by Anthropic or Codex by OpenAI). That provider receives the text, and the content of an attachment once the program opens it, including personal details in them, and processes it under its own terms and privacy policy; the answer comes back to the phone. The app asks before the first message or routine. The consent can be withdrawn any time in the app under Settings (the gear at the top right) › Privacy › “Send to the AI program on my Mac”. Then nothing new goes out: no messages, attachments or routines, and messages still on their way stay on the iPhone. Only answers to questions already waiting still reach the Mac.

**How messages travel.** In the same Wi-Fi the iPhone talks to the Mac directly. Elsewhere, messages go through the
private iCloud database of the user's own Apple account (CloudKit), if the Mac app reads iCloud; a Mac that does not
is reached only in the same Wi-Fi, and nothing is stored in iCloud for it. Every message, photo and file is encrypted end to end with
a key that only the Mac and the iPhone have; Apple stores only the encrypted record. A record is deleted once the
other device has saved it. One the other device never fetches is no longer used after seven days and is deleted at the
next clean-up, which runs while Mochi Squad is open on the Mac or the iPhone; until then it stays in the user's iCloud,
encrypted. There is no deletion that runs while neither app is open.

**What stays on the iPhone.** The key of the pairing (keychain, this device only), the latest 300 lines of the
conversation, messages not yet confirmed by the Mac (at most seven days), the squad, the questions waiting and the
widget's state. Also the photos, scans and files you attached, until the Mac has them, and the files you fetched from
the Mac (they can hold personal details, such as receipts). All of it is protected until the first unlock and bound to one pairing; a switch to another Mac
removes it. “Disconnect” or deleting the app removes everything.

**Dictation, notifications, widget.** Speech is turned into text on the iPhone only; no audio leaves it.
Notifications, the widget and the Live Activity can show agent and squad names, the number of questions and the start
of an answer on the lock screen, depending on the iOS settings. The Live Activity can be turned off in the app under Settings › On this iPhone,
notification previews in the iOS settings.

**Your rights.** The data is on the user's own devices, in their iCloud and with the AI provider they chose; it can be
deleted there. For data at Apple or the AI provider their privacy policies and the user's rights against them apply
(GDPR Art. 15–21). Contact: the legal notice on mochi-squad.com.

## Deutsch

**Kurz gesagt.** Mochi fürs iPhone spricht nur mit deinem eigenen Mac. Der Entwickler von Mochi Squad betreibt keinen
Server und erhält keine deiner Daten: kein Konto, keine Analyse, keine Werbung, kein Tracking.

**Deine Nachrichten und der KI-Anbieter.** Was du schreibst oder diktierst, die Fotos, Scans und Dateien, die du anhängst, die Routinen, die du startest oder speicherst, und deine Antworten auf Fragen gehen an Mochi Squad auf deinem Mac. Der Mac legt Anhänge im Ordner des Squads ab und übergibt die Nachricht mit den Namen der angehängten Dateien an das KI-Programm, das du auf dem Mac eingerichtet hast (Claude Code von Anthropic oder Codex von OpenAI). Dieser Anbieter erhält den Text und, sobald das Programm einen Anhang öffnet, auch dessen Inhalt, einschließlich persönlicher Angaben darin, und verarbeitet ihn nach seinen eigenen Bedingungen und seiner Datenschutzerklärung; die Antwort kommt aufs iPhone zurück. Die App fragt vor der ersten Nachricht oder Routine. Die Einwilligung lässt sich jederzeit in der App widerrufen: Einstellungen (Zahnrad oben rechts) › Datenschutz › „An das KI-Programm meines Macs senden“. Dann geht nichts Neues mehr hinaus, weder Nachrichten noch Anhänge noch Routinen, und Nachrichten, die noch unterwegs waren, bleiben auf dem iPhone. Nur Antworten auf bereits wartende Fragen erreichen den Mac weiterhin.

**Wie Nachrichten reisen.** Im selben WLAN spricht das iPhone direkt mit dem Mac. Unterwegs gehen Nachrichten über die
private iCloud-Datenbank des eigenen Apple-Kontos (CloudKit), wenn die Mac-App iCloud liest; ein Mac, der das nicht
tut, ist nur im selben WLAN erreichbar, und für ihn wird nichts in iCloud abgelegt. Jede Nachricht, jedes Foto und jede Datei ist Ende-zu-Ende verschlüsselt, mit einem Schlüssel, den nur Mac und iPhone haben; Apple speichert nur den verschlüsselten
Datensatz. Ein Datensatz wird gelöscht, sobald das andere Gerät ihn gespeichert hat. Einen, den das andere Gerät nie
abholt, verwendet Mochi nach sieben Tagen nicht mehr und löscht ihn bei der nächsten Bereinigung; die läuft, während
Mochi Squad auf dem Mac oder dem iPhone geöffnet ist. Bis dahin bleibt er verschlüsselt in der eigenen iCloud. Eine
Löschung, die ohne geöffnete App läuft, gibt es nicht.

**Was auf dem iPhone bleibt.** Der Schlüssel der Kopplung (Schlüsselbund, nur dieses Gerät), die letzten 300 Zeilen
des Gesprächs, vom Mac noch nicht bestätigte Nachrichten (höchstens sieben Tage), das Squad, die wartenden Fragen und
der Stand des Widgets. Dazu die Fotos, Scans und Dateien, die du angehängt hast, bis der Mac sie hat, und die Dateien,
die du vom Mac geholt hast (sie können persönliche Angaben enthalten, etwa Belege). Alles ist bis zur ersten Entsperrung geschützt und an eine Kopplung gebunden; ein Wechsel zu
einem anderen Mac entfernt es. „Trennen“ oder das Löschen der App entfernt alles.

**Diktat, Mitteilungen, Widget.** Sprache wird nur auf dem iPhone in Text umgewandelt; kein Audio verlässt es.
Mitteilungen, Widget und Live-Aktivität können je nach iOS-Einstellung Namen von Agenten und Squad, die Zahl der
Fragen und den Anfang einer Antwort auf dem Sperrbildschirm zeigen. Die Live-Aktivität lässt sich in der App unter Einstellungen › Auf diesem iPhone abschalten, die Vorschau von Mitteilungen in den iOS-Einstellungen.

**Deine Rechte.** Die Daten liegen auf den eigenen Geräten, in der eigenen iCloud und beim gewählten KI-Anbieter und
lassen sich dort löschen. Für Daten bei Apple oder beim KI-Anbieter gelten deren Datenschutzerklärungen und die Rechte
ihnen gegenüber (DSGVO Art. 15–21). Kontakt: Impressum auf mochi-squad.com.
