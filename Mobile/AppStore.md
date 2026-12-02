# Mochi Squad für iPhone

Die redaktionell maßgebliche Fassung der Store-Texte (Längen, Keywords, Screenshots) liegt beim Herausgeber außerhalb des Repos. Diese Datei hält dieselbe Wortwahl („Squad“, nie „Team“) und das Verhalten des Builds fest; bei Abweichungen gilt das Verhalten der App.

## Deutsch

- **Name** Mochi Squad · Ausweichname bei belegtem Namen „Mochi Squad: KI-Agenten“
- **Untertitel** Deine KI-Agenten auf dem Mac
- **Kategorie** Produktivität
- **Keywords** ai,assistent,fernsteuerung,koordinator,routine,automatisierung,chat,aufgaben,workflow,coding,bot,llm

### Beschreibung

Du brauchst Mochi Squad auf deinem Mac (kostenlos auf mochi-squad.com) und Claude Code oder Codex mit eigenem Abo. Zum Ausprobieren reicht die Demo auf deinem iPhone.

Frag deinen Koordinator, wie weit ein Squad ist, oder gib ihm eine neue Aufgabe. Du siehst den Squad-Chat vom Mac auf deinem iPhone, erkennst, welche Agenten gerade arbeiten, und kannst gespeicherte Routinen starten. Dein Mac führt die Arbeit aus.

Was du schreibst, gibt dein Mac an das dort eingerichtete KI-Programm (Claude Code oder Codex) weiter; dessen Anbieter verarbeitet den Text über dein eigenes Abo. Die App fragt dich vorher.

Scanne einmal den QR-Code in den Mac-Einstellungen. Du brauchst kein Mochi-Konto. Im selben WLAN verbinden sich die Geräte direkt. Unterwegs laufen die Nachrichten über deine private iCloud, wenn deine Version von Mochi Squad für den Mac das unterstützt; sonst ist dein Mac nur im selben WLAN erreichbar. Nachrichten zwischen iPhone und Mac sind Ende-zu-Ende verschlüsselt. Mochi Squad betreibt dafür keinen Server.

### Hinweise für die App-Prüfung

Auf dem Startbildschirm „Erst mal umschauen“ antippen. Die Demo zeigt ein Beispiel-Squad mit festen, simulierten Antworten: Im Chat eine Frage schreiben (Antwort ist ein Demo-Hinweis), die Frage von Otto mit „Erlauben“ oder „Ablehnen“ beantworten, über die Gesichter oben links das Squad mit seinen Agenten öffnen und dort unter „Routinen“ eine Routine starten; nach einigen Sekunden erscheint ein als Demo gekennzeichnetes Ergebnis im Chat. Eine eigene Nachricht lange drücken › „Als Routine speichern“ legt eine Routine mit den gewählten Tagen an, die danach auf der Squad-Seite unter „Routinen“ steht. Das Zahnrad oben rechts öffnet die Einstellungen mit der Datenschutzerklärung und „Demo beenden und Mac verbinden“. Kopplung, echte Zustellung, iCloud und Dateien des Macs lassen sich in der Demo nicht nachvollziehen. Die Demo funktioniert ohne Mac, Anmeldung und Kamerazugriff.

Für die echte Verbindung erzeugt Mochi Squad auf dem Mac unter Einstellungen › Handy & Messenger › Mochi-App fürs iPhone › Einrichten einen Kopplungscode. Die Kamera liest diesen QR-Code. Das lokale Netzwerk dient der Erkennung des Macs über Bonjour und dem direkten Nachrichtenaustausch.

## English

- **Name** Mochi Squad · Alternative if unavailable “Mochi Squad: AI Agents”
- **Subtitle** Your AI agents on your Mac
- **Category** Productivity
- **Keywords** assistant,remote,control,coordinator,routine,automation,chat,tasks,workflow,coding,llm,companion

### Description

Requires Mochi Squad on your Mac (free at mochi-squad.com) and Claude Code or Codex with your own subscription. Try the demo on your iPhone to explore first.

Ask your coordinator how a squad is going or give it a task. Follow the conversation from your Mac, see which agents are working, and start a saved routine. Your Mac does the work.

Your Mac hands what you write to the AI program set up there (Claude Code or Codex), whose provider processes it under your own subscription. The app asks you first.

Scan the QR code in the Mac app’s settings to pair. There’s no Mochi account to create. On the same Wi-Fi, your devices connect directly. Away from home, messages travel through your private iCloud when your version of Mochi Squad for Mac supports it; otherwise your Mac is reached only on the same Wi-Fi. Messages between your iPhone and Mac are end-to-end encrypted. Mochi Squad operates no server for this connection.

### App Review notes

Tap “Look around first” on the welcome screen. The demo shows a sample squad with fixed, simulated answers: send a chat message (the reply is a demo note), answer Otto’s question with “Allow” or “Deny”, tap the faces at the top left to open the squad with its agents, and run a routine under Routines there; after a few seconds a result marked as demo appears in the chat. Touch and hold one of your own messages › “Save as routine” saves a routine with the chosen days, which then shows under Routines on the squad page. The gear at the top right opens Settings with the privacy policy and “End the demo and connect a Mac”. Pairing, real delivery, iCloud and the Mac’s files cannot be tried in the demo. No Mac, sign-in or camera permission is needed for the demo.

For live use, Settings › Phone & messengers › Mochi app for iPhone › Set up on the Mac generates a pairing code. Camera access lets the iPhone scan that QR code. Local network access lets it discover the Mac using Bonjour and exchange messages directly.

## App Store Connect

- Support für beide Sprachen: [Mochi Squad](https://mochi-squad.com/). Datenschutz: `https://mochi-squad.com/de/iphone-datenschutz.html` (DE) und `https://mochi-squad.com/iphone-privacy.html` (EN), beide mit dem Text aus `Mobile/PRIVACY.md`. In der App steht die Erklärung unter Einstellungen (Zahnrad) › Datenschutz und auf dem Startbildschirm.
- **App Privacy** Vorschlag „Data Not Collected“. Die iPhone-App sendet weder Analysedaten noch Chatinhalte an den Herausgeber. Der Transport erfolgt zwischen den gekoppelten Geräten oder verschlüsselt über die private CloudKit-Datenbank des Nutzers. Der Mac gibt Chatinhalte an den dort eingerichteten KI-Anbieter weiter; die App holt dafür vor der ersten Nachricht eine Einwilligung ein und nennt den Weg in der Datenschutzerklärung. Ob Apple diese Weitergabe über den Mac als „Data Collected“ (Dritte) wertet, ist offen: Der Herausgeber entscheidet das vor der Einreichung anhand von Apples Definitionen. [Apples Definitionen](https://developer.apple.com/app-store/app-privacy-details/)
- **Exportkontrolle** Die App nutzt Apples CryptoKit für ChaChaPoly und HKDF. Für die Frage nach selbst implementierten oder außerhalb des Betriebssystems mitgelieferten Algorithmen spricht das für „None of the algorithms mentioned above“. Fabian bestätigt die Einstufung für die endgültige Binärdatei und die Vertriebsländer. [Apples Leitfaden](https://developer.apple.com/help/app-store-connect/manage-app-information/determine-and-upload-app-encryption-documentation/)
- **Bildgrößen** Je Sprache einen vollständigen Satz in 6,9″ verwenden. Apple verlangt die 6,5″-Bilder, wenn kein Satz in 6,9″ vorliegt. [Apple-Spezifikation](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/)

For the English listing, use [Mochi Squad support](https://mochi-squad.com/) and the privacy page `https://mochi-squad.com/iphone-privacy.html` (text of `Mobile/PRIVACY.md`). The suggested privacy answer is **Data Not Collected**. The iPhone app has no analytics SDK and sends no conversation data to the publisher. Chat frames travel directly to the paired Mac or through the user's private iCloud database. The Mac hands chat content to the AI provider configured there; the app asks for consent before the first message and explains this in its privacy policy. Whether Apple counts that as third-party collection is the publisher's call before submission. [Apple’s privacy definitions](https://developer.apple.com/app-store/app-privacy-details/)

For export compliance, the app calls the ChaChaPoly and HKDF implementations supplied with Apple's CryptoKit. The proposed answer to the question about encryption algorithms implemented by the app is **None of the algorithms mentioned above**. The publisher confirms the declaration for the shipping binary and distribution territories. [Apple’s encryption documentation](https://developer.apple.com/help/app-store-connect/manage-app-information/determine-and-upload-app-encryption-documentation/)
