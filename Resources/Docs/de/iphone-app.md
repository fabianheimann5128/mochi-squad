---
title: iPhone-App
summary: Schreib oder sprich vom iPhone aus mit deinem Koordinator, beantworte die Fragen deiner Agenten und sieh deinen Squad auf einen Blick. Die App gibt es nicht im App Store; du baust sie selbst mit Xcode.
app: 0.3.2
---

> [!NOTE]
> Die iPhone-App gibt es **nicht im App Store**. Du baust sie selbst mit Xcode aus dem Ordner `Mobile/` im Quellcode auf `main` und lässt sie im iOS-Simulator oder auf deinem eigenen iPhone laufen. Sie koppelt sich mit der Mac-App aus dem [Download](install.md) oder mit einer, die du selbst gebaut hast.

## Was sie kann {#what-it-does}

Du koppelst die iPhone-App über einen QR-Code mit deinem Mac. Danach kannst du deinem Koordinator schreiben oder mit ihm sprechen, die Fragen deiner Agenten beantworten, eine Aufgabe als Routine speichern, zu Mochis [Vorschlägen](coordinator.md#mochi-looks-after-your-squads) Ja sagen und deinen Squad in einem Widget und einer Live-Aktivität sehen.

**Zum Sprechen gedrückt halten**, wie bei einer Sprachnachricht: Loslassen schickt sie ab, nach links wischen bricht ab, nach oben wischen lässt dich freihändig weitersprechen. Die Spracheingabe wird auf dem iPhone selbst erkannt, kennt die Namen der Agenten deines Squads, und ihre Sprache richtet sich nach deinem iPhone.

## Selbst bauen {#build-it}

Du brauchst einen Mac mit Xcode.

```bash
git clone https://github.com/fabianheimann5128/mochi-squad.git
cd mochi-squad
open Mobile/MochiPhone.xcodeproj
```

- **Simulator:** Wähl das Schema `MochiPhone` und einen iPhone-Simulator und starte. Ein Apple-Team brauchst du dafür nicht.
- **Dein eigenes iPhone:** Fassungen fürs Gerät werden mit deinem eigenen Apple-Entwicklerteam signiert. Die Team-ID ist persönlich und gehört nicht ins Repository: Trag sie einmal pro Checkout in `Mobile/Signing.local.xcconfig` ein, das git ignoriert:

  ```bash
  echo 'DEVELOPMENT_TEAM = <deine Team-ID>' > Mobile/Signing.local.xcconfig
  ```

  Statt der Datei kannst du auch `DEVELOPMENT_TEAM=<deine Team-ID>` an einen `xcodebuild`-Befehl anhängen. Committe deine Team-ID nie.

Eine selbst gebaute Kopie aktualisiert sich nicht von selbst. Für eine neuere Version holst du den neuen Stand und baust noch einmal.

## Mit dem Mac koppeln {#pair-with-your-mac}

1. Öffne am Mac die [Einstellungen](settings.md). Klick unter **Handy & Messenger** neben **Mochi-App fürs iPhone** auf **Einrichten** und dann auf **Code anzeigen**.
2. Öffne auf dem iPhone die App, tippe auf **Mit Mac verbinden** und scanne den Code.

Code und Link enthalten beide deinen Kopplungsschlüssel. Behalte sie für dich. In den Einstellungen steht danach *verbunden mit …*, dazu **Anderes iPhone verbinden** und **Entfernen**. Koppelst du das Handy mit einem anderen Mac, löscht es alles vom vorherigen.

## Die Verbindung {#the-connection}

- **Im selben WLAN.** Eine selbst gebaute Kopie hat keine iCloud-Verbindung. Das Handy erreicht den Mac deshalb nur im selben lokalen Netzwerk. Der Mac sagt dazu *Diese Version erreicht das Handy nur im selben WLAN.*
- **Verschlüsselt.** Nachrichten zwischen Handy und Mac sind Ende-zu-Ende-verschlüsselt, und kein Server von Mochi Squad ist beteiligt.
- **Mac an.** Mochi Squad muss auf dem Mac offen und der Mac wach sein. Mehr dazu unter [Den Mac wach halten](keep-awake.md).

## Fotos, Scans und Dateien {#photos-scans-files}

- **Schicken:** Das **+** neben dem Nachrichtenfeld bietet **Foto aufnehmen**, **Fotos auswählen**, **Dokument scannen** (wird zu einem PDF; nur wo das iPhone scannen kann) und **Datei auswählen**. Bis zu sechs gehen mit einer Nachricht mit, jede bis 25 MB. Nach der Kamera wird erst gefragt, wenn du sie wählst.
- **Wo ein Auftrag steht:** Unter deiner Nachricht zeigt das Handy *Gesendet*, *Angekommen*, *Arbeitet* oder *Braucht dich*.
- **Dateien aus einer Antwort holen:** Eine Datei, die die Antwort nennt, erscheint mit **Holen**. Ist sie auf dem Handy, zeigt **Öffnen** sie an, und der Teilen-Knopf gibt sie weiter.

## Was die Belege bedeuten {#receipts}

Unter deinen Nachrichten zeigt das iPhone, was wirklich passiert ist:

- **Zugestellt** heißt: Der Mac hat die Nachricht auf seiner Festplatte gespeichert. Erst dann bestätigt er sie, und er hebt sie auf, bis sie erledigt ist. Kommt keine Bestätigung, schickt das Handy die Nachricht bis zu 30 Minuten lang von selbst erneut; danach zeigt es sie als nicht zugestellt an, und du kannst sie noch einmal senden.
- **Gelesen** heißt: Der Verlauf des Programms deines Koordinators enthält genau diese Nachricht (bei einem Stichwort wie `#report`: Die Routine ist gestartet). Ohne diesen Beleg bleibt die Nachricht *Zugestellt*.
- **Nicht weitergegeben · nochmal** heißt: Der Mac hat die Nachricht, konnte sie aber nicht übergeben, zum Beispiel weil keine Sitzung sie angenommen hat, die Routine nicht gestartet ist oder sie nach einem Neustart des Mac zu alt war. *Nochmal* schickt sie als neue Nachricht. Eine Nachricht, die einmal an ein Programm übergeben wurde, wird nie von selbst ein zweites Mal übergeben, auch nicht nach einem Neustart.

## Fragen und Aufgaben auf dem Handy {#questions-and-tasks-on-the-phone}

- **Der richtige Squad.** Nach dem Koppeln sendet das Handy nichts, bis es den Squad des Mac kennt. Eine Nachricht geht immer an den Squad, für den sie geschrieben wurde. Ist dieser Squad auf dem Mac nicht mehr offen, fragt dich das Handy, ob du sie noch einmal schicken oder verwerfen möchtest.
- **Du entscheidest nur über das, was du lesen kannst.** Das Handy bietet „Erlauben“ oder „Mach“ nur an, wenn die ganze Frage oder Aufgabe angekommen ist. Lange Texte öffnest du mit „Alles zeigen“. Fragen kommen in der Sprache des Handys.
- **Nicht auf dem Sperrbildschirm.** Eine Frage zu einem Ordner zeigt in der Mitteilung den vollständigen Pfad, und du entscheidest sie in der App. Eine Frage, deren Anfang auf dem Bildschirm des Mac nicht zu sehen ist, beantwortest du nur am Mac.
- **Abowechsel** werden nur am Mac gefragt. Mehr dazu unter [Wenn ein Abo aufgebraucht ist](chatgpt-plans.md#go-on-when-a-plan-is-used-up).

Wer dein entsperrtes Handy hat, kann deinem Koordinator Aufgaben geben, also wähl seine [Zugriffsstufe](access-levels.md) mit Bedacht.
