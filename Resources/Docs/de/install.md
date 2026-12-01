---
title: Herunterladen und installieren
summary: So kommt Mochi Squad auf deinen Mac. Das dauert eine Minute, und du brauchst dafür kein Terminal.
app: 0.3.2
---

## Was du brauchst {#what-you-need}

- Einen Mac mit macOS 14 (Sonoma) oder neuer. Es läuft auf Macs mit Apple silicon genauso wie auf Intel-Macs.
- Claude Code mit einem Claude-Abo, in dem es enthalten ist (Pro, Max, Ultra oder ein Team- oder Enterprise-Platz), oder Codex mit einem ChatGPT-Abo (Plus, Pro, Business, Enterprise oder Edu; Free und Go mit engen Limits). Eins von beiden reicht. Mehr dazu unter [Was es kostet](pricing.md#your-plan-what-you-may-already-pay).
- Apples Befehlszeilenwerkzeuge. Falls sie fehlen, installiert die App sie beim ersten Start für dich.
- Nur wenn du WhatsApp nutzen willst: [Node.js](https://nodejs.org) 20 oder neuer.

Mochi Squad selbst ist kostenlos, und API-Schlüssel brauchst du keine.

## Installieren {#install}

1. [Lade Mochi Squad herunter](https://github.com/fabianheimann5128/mochi-squad/releases/latest/download/MochiSquad.dmg). Ältere Versionen findest du auf der [Release-Seite](https://github.com/fabianheimann5128/mochi-squad/releases).
2. Öffne das Disk-Image.
3. Zieh **Mochi Squad** in den Ordner **Programme**.
4. Starte Mochi Squad aus dem Programme-Ordner.

## In den Programme-Ordner verschieben {#move-to-applications}

Ein Update ersetzt die App dort, wo sie liegt. Auf dem Disk-Image geht das nicht, weil ein Disk-Image schreibgeschützt ist, und eine Kopie in „Downloads“ hat macOS beim ersten Start womöglich an einen versteckten, schreibgeschützten Ort verlegt. Startest du Mochi Squad vom Disk-Image, aus „Downloads“ oder von so einem Ort, fragt die App deshalb einmal: *Mochi Squad in den Programme-Ordner verschieben?* *Dann funktionieren Updates automatisch.*

- **Verschieben** kopiert die App in den Programme-Ordner, oder in „Programme“ in deinem Benutzerordner, wenn der Hauptordner Admin-Rechte bräuchte. Eine ältere Kopie dort kommt in den Papierkorb. Danach öffnet sich die App vom neuen Ort aus, und das Disk-Image wird ausgeworfen.
- **Nicht jetzt** lässt alles, wie es ist. Für denselben Ort kommt die Frage nicht wieder; du kannst die App jederzeit selbst in den Programme-Ordner ziehen.

Deine Agenten, Chats und Einstellungen liegen nicht in der App selbst und bleiben deshalb, wo sie sind ([Wo deine Daten liegen](data.md)). Klappt das Verschieben nicht, meldet die App *Mochi Squad ließ sich nicht verschieben* und bittet dich, sie im Finder in den Programme-Ordner zu ziehen.

Das Disk-Image ist mit der Developer ID des Maintainers signiert und von Apple notarisiert. Deshalb öffnet macOS die App, ohne vor einem unbekannten Entwickler zu warnen.

> [!NOTE]
> Der Download enthält Version **0.3.2**, die Version, die diese Doku beschreibt. Er enthält nur die Mac-App. Die iPhone-App gibt es nicht im App Store; du baust sie selbst mit Xcode, siehe [iPhone-App](iphone-app.md).

## Den Download prüfen {#check-the-download}

Beim Öffnen prüft macOS die Signatur von selbst. Wenn du lieber selbst nachsehen willst, kopier die App in den Programme-Ordner und gib dann im Terminal ein:

```bash
spctl --assess --verbose "/Applications/Mochi Squad.app"
```

In der Ausgabe sollte *accepted* und *source=Notarized Developer ID* stehen. Auf der [Release-Seite](https://github.com/fabianheimann5128/mochi-squad/releases) findest du außerdem für jede Datei eine SHA-256-Prüfsumme, und gebaut wird die App aus dem öffentlichen Quellcode.

Weiter geht es mit dem [ersten Start](first-launch.md).

## Die App selbst aus dem Quellcode bauen {#build-it-from-source-instead}

Wenn du die App lieber selbst baust, brauchst du Apples Befehlszeilenwerkzeuge mit Swift 6 oder neuer.

```bash
git clone https://github.com/fabianheimann5128/mochi-squad.git
cd mochi-squad
./setup.sh
```

Der Quellcode auf `main` ist Version 0.3.2. `setup.sh` prüft, ob alles da ist, baut die Mac-App, legt sie unter `~/Applications/Mochi Squad.app` ab und startet sie. Beim ersten Mal dauert das ein paar Minuten. Für ein Update beendest du die App, holst dir mit `git pull` den neuen Stand und startest `./setup.sh` noch einmal.

> [!NOTE]
> Eine selbst gebaute App sucht nicht von allein nach Updates. Das kann nur der signierte Download.

## Deinstallieren {#uninstall}

Beende die App und zieh sie in den Papierkorb. Wenn auch ihre Daten verschwinden sollen, folge der Anleitung unter [Zurücksetzen](data.md#resetting).
