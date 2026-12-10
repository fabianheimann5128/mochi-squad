# Mochi fürs iPhone: in den App Store bringen

Das hier kannst nur du machen, weil es dein Apple-Konto braucht.
Der Code ist fertig. Arbeite die Schritte der Reihe nach ab. Hake ab, was erledigt ist.

**Zeichen:**
- ⏳ = geht erst, wenn eine Mac-Version von Mochi Squad **mit iCloud** veröffentlicht ist (bis einschließlich 0.6.0 ist es keine).
- 🌐 = im Browser auf developer.apple.com oder appstoreconnect.apple.com.
- 🖥 = in Xcode auf deinem Mac.

**Wichtig vorab:** Unterwegs (über iCloud) klappt erst, wenn die Mac-App **mit iCloud signiert** ist. Bis einschließlich 0.6.0 ist sie das nicht (Stand 10.12.2026). Prüfe es bei jeder neuen Mac-Version (Schritt 9).
Und: Eine iPhone-App, die du direkt aus Xcode startest, nutzt die **Entwicklungs**-Datenbank von iCloud. Die fertige Mac-App nutzt die **Produktions**-Datenbank. Die beiden sehen sich nicht. Teste „unterwegs" deshalb nur mit einer **TestFlight**-Version auf dem iPhone.

---

## Teil A: Apple-Konto einrichten (einmalig, ca. 20 Min.)

1. 🌐 Öffne developer.apple.com › Account › **Certificates, Identifiers & Profiles**.
2. 🌐 **iCloud-Container anlegen:** Identifiers › Plus › **iCloud Containers** › Name „Mochi Link", ID `iCloud.dev.mochisquad.link` › Register.
3. 🌐 **App Group anlegen:** Identifiers › Plus › **App Groups** › ID `group.dev.mochisquad.phone` › Register.
4. 🌐 **App-ID iPhone-App:** Identifiers › Plus › **App IDs** › App › Bundle ID `dev.mochisquad.phone`. Haken setzen bei:
   - **iCloud** (CloudKit) › Configure › Container `iCloud.dev.mochisquad.link` auswählen
   - **Push Notifications**
   - **App Groups** › Configure › `group.dev.mochisquad.phone`
5. 🌐 **App-ID Widget:** Bundle ID `dev.mochisquad.phone.widget`. Haken nur bei **App Groups** › `group.dev.mochisquad.phone`.
6. 🌐 **App-ID Mac-App:** Bundle ID `dev.mochisquad.app` (falls es sie schon gibt: bearbeiten). Haken nur bei **iCloud** (CloudKit, „Include CloudKit support") › Container `iCloud.dev.mochisquad.link`. Kein Push nötig: der Mac schaut alle paar Sekunden selbst nach.

## Teil B: Mac-App mit iCloud (für die nächste Mac-Version)

7. 🌐 Profiles › Plus › **Developer ID** (unter „Distribution") › App ID `dev.mochisquad.app` › dein Developer-ID-Zertifikat › Name „Mochi Squad iCloud" › Generate › **Download**.
8. Benenne die Datei um in `MochiSquad.provisionprofile` und lege sie in den Ordner `Resources/` des Projekts.
   - Sie wird **nicht** in Git hochgeladen (steht in `.gitignore`). Gut so: sie ist persönlich.
9. Baue die Mac-App wie immer mit `install.sh` und deiner Developer ID. Am Ende muss stehen: **„iCloud: CloudKit entitlement present."**
   - Steht dort „iCloud: none", fehlt die Datei aus Schritt 8.

## Teil C: iCloud-Datenbank für die echte App freischalten

10. 🖥 Öffne `Mobile/MochiPhone.xcodeproj`. Starte die App einmal auf deinem iPhone (Kabel oder WLAN) und verbinde sie mit dem Mac.
11. Schick vom iPhone **unterwegs** eine Nachricht (WLAN am iPhone aus, mobile Daten an). Damit legt iCloud den Datentyp in der Entwicklungs-Datenbank an.
    - Alternativ von Hand, siehe Schritt 13.
12. 🌐 Öffne icloud.developer.apple.com › **CloudKit Console** › Container `iCloud.dev.mochisquad.link` › **Development** › Schema › Record Types.
13. Prüfe, dass es genau diesen Typ gibt (sonst „+" und so anlegen):
    - Record Type **`LinkFrame`** mit vier Feldern:
      - `tag` – String
      - `to` – String
      - `payload` – Bytes
      - `alert` – Int64, mit Index **„Queryable"**
    - **Nur `alert` braucht einen Index.** Die Apps lesen die Nachrichten nur als „Änderungen in der Zone", nie per Suche. `alert` markiert eine neue Frage eines Agenten: Dafür zeigt iCloud auf dem iPhone eine sichtbare Mitteilung („Mochi hat eine Frage an dich."), auch wenn die App geschlossen ist. (Wer die Einträge in der Console anschauen will, darf zusätzlich `recordName` als „Queryable" anlegen. Muss aber nicht.)
    - Fehlt `alert` in Production, geht nichts kaputt: Der Mac speichert die Nachricht dann ohne die Markierung, und es bleibt bei der stillen Push-Nachricht.
    - Die Zone `MochiLink` und die beiden Abos für die Push-Nachrichten legen die Apps selbst an. Dafür musst du nichts tun.
14. 🌐 Klicke **„Deploy Schema Changes…"** › nach **Production** › bestätigen.
    - Ohne diesen Schritt geht „unterwegs" in TestFlight und im App Store **nicht**.

## Teil D: App in App Store Connect anlegen

15. 🌐 appstoreconnect.apple.com › Apps › Plus › **Neue App**:
    - Plattform: iOS · Name: „Mochi Squad" (oder wie im Store-Text) · Sprache: Deutsch oder Englisch
    - Bundle ID: `dev.mochisquad.phone` · SKU: z. B. `mochi-phone`
16. **App-Datenschutz** › „Daten erheben" › **Nein, wir erheben keine Daten** („Data Not Collected").
    - Warum das stimmt: Nachrichten gehen nur zwischen deinem iPhone und deinem Mac, direkt im WLAN oder verschlüsselt über die private iCloud des Nutzers. Du als Entwickler siehst nichts davon. Kein Tracking, keine Analyse.
17. **Datenschutz-URL** eintragen (Pflicht):
    - Englisch: `https://mochi-squad.com/iphone-privacy.html`
    - Deutsch: `https://mochi-squad.com/de/iphone-datenschutz.html`
    - Beide Seiten enthalten den Text aus `Mobile/PRIVACY.md`. Vorher im Browser öffnen und prüfen, dass sie online sind.
18. Kategorie: **Produktivität**. Altersfreigabe: Fragebogen Frage für Frage nach dem ausgelieferten Build beantworten, nicht pauschal. Zu bedenken: Die App gibt frei formulierten Text an eine KI auf dem eigenen Mac und zeigt deren Antworten (keine Moderation in der App); es gibt keinen Chat mit anderen Menschen, keinen Web-Browser in der App, keine Käufe. Die Antworten und die Einstufung legst du fest. [Apples Definitionen](https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions)
19. Nur iPhone: Die App ist **nur fürs iPhone** gebaut (kein iPad). Du brauchst nur iPhone-Bildschirmfotos.

## Teil E: Hochladen

20. 🖥 In Xcode oben als Ziel **„Any iOS Device (arm64)"** wählen.
21. 🖥 Menü **Product › Archive**. Warten.
    - Xcode nimmt dein Team aus `Mobile/Signing.local.xcconfig`. Diese Datei bleibt nur bei dir.
22. 🖥 Im Fenster „Organizer": **Distribute App** › **App Store Connect** › **Upload** › alles bestätigen.
    - Xcode stellt Push und iCloud dabei automatisch auf „Production" um. Das ist richtig.
23. Version und Build stehen in Xcode unter `MARKETING_VERSION` und `CURRENT_PROJECT_VERSION` (beim Schreiben: 0.3.3 und 8). Jeder Upload braucht eine höhere Build-Nummer als der letzte.

## Teil F: TestFlight (selbst testen)

24. 🌐 App Store Connect › deine App › **TestFlight**. Nach ca. 10–30 Min. ist der Build da.
25. **Exportkonformität** (fragt Apple vielleicht nicht, weil die App es schon sagt):
    - Antwort: Die App nutzt **nur Verschlüsselung, die in Apples Betriebssystem eingebaut ist** (CryptoKit: ChaChaPoly, HKDF, HMAC) → **ausgenommen**, keine Unterlagen nötig.
    - Im Code steht dafür `ITSAppUsesNonExemptEncryption = NO`. Wenn du unsicher bist: frag kurz bei Apple oder einem Berater nach. Das kann ich nicht für dich entscheiden.
26. Füge dich als internen Tester hinzu. Installiere **TestFlight** auf dem iPhone und dann die App.
27. ⏳ **Test zu Hause:** Mac und iPhone im selben WLAN. Code scannen. Nachricht schicken. Antwort kommt in 1–2 Sekunden.
28. ⏳ **Test unterwegs:** WLAN am iPhone **aus**. Unter dem Namen steht „über iCloud". Nachricht schicken.
    - Bei offener App kommt die Antwort in ca. 5–10 Sekunden.
    - Ist die App im Hintergrund, kommt eine Mitteilung meist nach Sekunden. iOS kann stille Push-Nachrichten verzögern; eine neue Frage eines Agenten kommt trotzdem als sichtbare Mitteilung von iCloud (dafür muss `alert` aus Schritt 13 in Production sein).
    - Steht dort „nur im selben WLAN": Der Mac hat kein iCloud → zurück zu Teil B.
    - Steht dort „iCloud ist aus": Am iPhone in iCloud anmelden.
29. ⏳ **Test Wechsel:** Mitten im Gespräch WLAN aus- und wieder einschalten. Die Unterhaltung geht weiter, nichts kommt doppelt.

## Teil G: Zur Prüfung einreichen

30. 🌐 App Store Connect › die neue Version › Bildschirmfotos und Texte › den eben hochgeladenen Build auswählen.
31. **Hinweise für die Prüfung (Review Notes)** – diesen Text einfügen:

    > Mochi is the companion app for Mochi Squad, a free Mac app (mochi-squad.com). It pairs with the user's own Mac by scanning a QR code; there is no account and no server. To try the app without a Mac, tap "Look around first" on the start screen: a demo with a sample squad and fixed, simulated answers opens. You can chat (the reply is a demo note), answer Otto's sample question with "Allow" or "Deny", tap the faces at the top left to open the squad and its routines, start a routine there (a result marked as demo follows after a few seconds) and save one of your messages as a routine (touch and hold it). The gear at the top right opens Settings with the privacy policy and "End the demo and connect a Mac". Pairing, real delivery and iCloud cannot be tried in the demo. Before the first real message the app explains that the Mac hands it to the AI program set up there (Claude Code or Codex) and asks for consent; the privacy policy is in the app (welcome screen and Settings › Privacy). Messages travel directly in the local network or, away from home, end-to-end encrypted through the private database of the user's own iCloud account. The camera is used only to scan the pairing code. The microphone records while the user speaks a message: until they let go of the microphone button, or, after sliding it up or with VoiceOver, until they tap Send or Discard. Speech recognition runs on the device.

32. **Anmeldedaten für die Prüfung:** „Keine Anmeldung nötig" ankreuzen (die Demo reicht).
33. ⏳ Am besten erst einreichen, wenn die Mac-Version mit iCloud online ist. Sonst funktioniert „unterwegs" für echte Nutzer noch nicht; zu Hause im selben WLAN geht es schon.
34. **Zur Prüfung einreichen.** Fertig.

---

### Wenn etwas hakt

- „Unterwegs" geht in TestFlight nicht: Schema in Production? (Schritt 14) · Mac-App mit iCloud? (Schritt 9) · Beide Geräte mit **derselben Apple-ID** in iCloud?
- Upload meckert über Push oder iCloud: App-ID-Haken prüfen (Schritt 4 und 5).
- Upload meckert über die Build-Nummer: in Xcode `CURRENT_PROJECT_VERSION` um 1 erhöhen.
