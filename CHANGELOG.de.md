# Was ist neu

## Nächste Version

- **Weiterarbeiten, wenn ein Abo aufgebraucht ist.** Ist das Abo eines Agenten am Limit, kann er mit einem anderen Abo von dir weitermachen: zuerst mit einem weiteren Abo desselben Programms, dann mit dem anderen Programm. Das übernehmende Abo bekommt den letzten Chat im Wortlaut (höchstens etwa 60.000 Zeichen), fasst ihn zusammen, und der Chat geht dort weiter; sobald das eigene Abo neu beginnt, wechselt der Agent zurück. In den Einstellungen wählst du: jedes Mal fragen, selbst wechseln oder warten. Selbst gewechselt wird nur innerhalb desselben Programms und nur, wenn die Verbrauchszahlen das Limit bestätigen; ein Wechsel zum anderen Programm wird immer vorher gefragt, auf einer Karte mit Abo, Firma und Modell. Routinen bleiben beim eigenen Abo des Agenten.
- **Mochi auf dem iPhone.** Per QR-Code koppeln, mit dem Koordinator schreiben, Rückfragen deiner Agenten beantworten, einen Auftrag als Routine speichern und deinen Squad im Widget und in einer Live-Aktivität sehen.
- **Halten zum Sprechen.** Mikrofon halten wie bei einer Sprachnachricht, loslassen schickt ab, wischen bricht ab, nach oben ziehen rastet ein.
- **Rückfragen in einfachen Worten.** Fragt das Programm eines Agenten etwas (Ordner vertrauen, Vollzugriff, ein Befehl), liest du es in einfachen Worten mit klaren Knöpfen, am Mac und auf dem iPhone; das iPhone bietet Knöpfe nur an, wenn die ganze Frage angekommen ist.
- **Mochi schaut nach deinen Squads.** In den Einstellungen einschalten: Mochi bemerkt eine fehlgeschlagene Routine, einen hängenden Agenten oder eine wartende Frage und schlägt etwas vor; es passiert nichts ohne dein Ja.
- **Agenten aus dem Chat.** Bitte deinen Koordinator um einen neuen Agenten mit Name, Rolle und Modell; er legt ihn an, und der Neue stellt sich im Squad-Chat vor.
- **Mehrere Claude-Abos.** Wie ChatGPT-Abos lassen sich weitere Claude-Abos anlegen und pro Agent wählen; die Verbrauchsanzeige zeigt jedes Abo.
- **Deine Sprache.** Bis du eine wählst, folgt die App deinem Mac: Deutsch für jedes Deutsch, sonst Englisch.
- **Für Routinen aufwecken.** Auf Wunsch weckt sich der Mac eine Minute vor einer Routine.
- **Squads.** Ein Team aus Agenten mit seinem Ordner heißt jetzt überall Squad, der Team-Chat Squad-Chat.
- **Rechtsklick auf einen Agenten.** Neuer Chat, Bearbeiten, als Routine einplanen, in eine Gruppe stecken, sein Wissen an einen Kollegen weitergeben, stoppen oder archivieren. Jeder Schritt erklärt in einem Fenster, was passiert.
- **Gruppen im Squad.** Steck Agenten in eine Gruppe wie „Facebook“; die Mitglieder wissen, woran die anderen zuletzt gearbeitet haben, und `@Facebook` im Squad-Chat erreicht alle.
- **Archiv.** Ein archivierter Agent verschwindet aus der Liste, dem Squad-Chat und der Reichweite des Koordinators, seine Routinen pausieren. Über das Archiv-Symbol oben in der Liste holst du ihn jederzeit zurück oder löschst seine Chats (in den Papierkorb) oder den Agenten.
- **Mochi Memory in Obsidian.** „Mit Obsidian verbinden“ findet deinen Vault von selbst und legt das Gedächtnis dort in einen Ordner „Mochi Memory“. Ein Schalter lässt eingeschränkte Agenten deine anderen Notizen in diesem Vault lesen, nur lesen, nie schreiben; er ist aus, bis du ihn einschaltest.
- **Vollzugriff ohne Startfragen.** Start- und Freigabefragen übernimmt die App für Agenten mit Vollzugriff, in Claude Code wie in Codex; echte Auswahlfragen bleiben bei dir. Vor kostenpflichtigen Aktionen soll der Agent dich fragen; das ist eine Anweisung an das Modell, keine Sperre. Der Koordinator kann für einen neuen Agenten Vollzugriff anfragen; du bestätigst mit einem Klick.
- **ChatGPT-Modelle direkt nach der Anmeldung.** Ein frisch angemeldetes Codex bietet seine Modelle sofort an.
- **Stabilere Verbindung zum iPhone.** Der Mac bestätigt eine Nachricht vom iPhone erst, wenn sie auf der Festplatte gespeichert ist, und hebt sie auf, bis sie erledigt ist. Eine Nachricht, die an ein Programm übergeben wurde, wird nicht von selbst ein zweites Mal übergeben, auch nicht nach einem Neustart. „Gelesen“ heißt: Der Verlauf des Koordinators enthält genau diese Nachricht; „Nicht weitergegeben“ heißt: Der Mac hat sie, konnte sie aber nicht übergeben, und du kannst sie noch einmal senden. Ein aktuelles iPhone sendet nichts, bevor es den Squad kennt, und der Mac gibt keine Nachricht weiter, die für einen anderen Squad geschrieben wurde (ältere iPhones nennen keinen Squad; ihre Nachrichten gehen an den Squad, mit dem der Mac gerade spricht).
- **Anfragen, Rückfragen, Verbrauch.** Vollzugriffs-Anfragen des Koordinators warten unter „Anfragen“ in der linken Leiste, solange die App läuft: eine pro Agent, höchstens 20 (die ältesten weichen), weg, wenn die App beendet wird; Rückfragen auf dem iPhone kommen in der Sprache des iPhones; Claude-Abos, die nur Routinen ausführen, zeigen ihren Verbrauch ebenfalls.
- **Neues Icon.** Der Koordinator-Mochi auf Marineblau, für Mac und iPhone; `tools/make-icon.sh` leitet das Mac-Icon aus dem iPhone-Icon ab.
- **Korrigiert nach der Prüfung vom 29. November:**
  - Eine Zeile auf dem Bildschirm allein wechselt kein Abo mehr; eine Vertretung auf einem entfernten Abo endet und fällt nie auf die Hauptanmeldung zurück; ein gestoppter Agent kehrt ohne bezahlten Lauf zurück.
  - Nachrichten, die während eines Wechsels ankommen, gehen an die neue Sitzung; Vollzugriffs-Anfragen sind an Programm, Modell und Abo im Einsatz gebunden.
  - Zusammenfassungen bekommen den Chat über die Standardeingabe statt über die Kommandozeile; Wissen weitergeben fasst mit dem Abo zusammen, das den Chat geschrieben hat.
  - Ordnerfragen und Fragen, deren Anfang nicht sichtbar ist, werden nicht auf dem Sperrbildschirm beantwortet; Ordnerfragen entscheidest du in der App, die anderen am Mac.
  - Das Routinenformular behält den Squad, für den es geöffnet wurde; die Kopplung mit einem anderen Mac löscht alles vom vorherigen; „Nochmal senden“ zählt ab dem neuen Versuch.
  - Claude-Routinen werden zeilenweise gelesen und behalten bei Fehlern die Ursache; Pulse überspringt nach einem Git-Fehler keine Commits mehr; ein fehlgeschlagener Abruf der Modellliste behält die alte Liste; eine ungültige Codex-Konfiguration bleibt unberührt.
  - Der Retry-Knopf funktioniert auch nach einem zweiten Startfehler; ein Agent wird erst gelöscht, wenn seine Chatliste gespeichert ist; „Chats löschen“ erkennt dieselbe Datei unter zwei Pfaden.
- Mochi liest Antworten nicht mehr vor; Diktieren bleibt.

## 0.2.1

- **Lange Chats aufräumen.** „Zusammenfassen und frisch weitermachen“ im Kontext-Tab schreibt eine kurze Zusammenfassung und macht in einem frischen Chat weiter; wird vorgeschlagen, sobald der Kontext voll wird.
- **Routinen vom Handy oder per Link starten.** Schick ein Stichwort wie #bericht per Telegram oder WhatsApp, oder öffne den Start-Link einer Routine aus Kurzbefehlen, Raycast oder einem Skript; mitgeschickter Text geht als Auftrag mit.
- **Klare Worte zu den Abos.** Die README erklärt, was Anthropic und OpenAI zur Nutzung des eigenen Abos mit Mochi Squad sagen.
- **Mochi Memory.** Deine Agenten merken sich Bleibendes über dich und deine Projekte und wissen es ab ihrem nächsten Start. Schlichte Notizen, die du in der App korrigierst oder in Obsidian öffnest.
- **Abo-Verbrauch auf einen Blick.** Ein Anzeiger in der linken Leiste zeigt, wie viel von deinen Claude- und ChatGPT-Abos verbraucht ist; bei 80 % und 95 % kommt eine Warnung, auch aufs Handy.
- **Routinen, die sich nur melden, wenn es zählt.** Alle paar Stunden oder wenn sich ein Ordner ändert, Ergebnis als Mitteilung und per Telegram oder WhatsApp, still, wenn es nichts Neues gibt.
- **Der Mac bleibt wach**, solange Agenten arbeiten; eine Einstellung hält ihn dauerhaft wach, für einen Mac, der dein Team laufen lässt.
- **Kontext und Mac auf einen Blick.** Ein Ringdiagramm zeigt, was den Kontext eines Agenten füllt; der Computer-Tab zeigt Prozessor, Speicher und Temperatur live.
- **Skills verknüpfen sich selbst.** Jeder Skill, den du in Claude Code oder Codex hast, ist ab dem ersten Start da und bleibt aktuell; neue oder geänderte Skills erscheinen von allein.
- **Skills-Fenster aufgeräumt.** Suche, Filter nach Herkunft, eine Zeile pro Skill und ein Menü, um ihn im Finder zu zeigen oder wegzulassen.
- **Genaue Modelle.** Claude-Agenten können Fable 5.2, Opus 5.5, Sonnet 5.5 oder Haiku 5.5 nutzen; Codex-Modelle tragen ihre echten Namen.
- **Lange Spracheingabe.** Wer lange spricht, verliert die ersten Sätze nicht mehr.
- **Ruhigere Chatliste.** Uhrzeiten brechen nicht mehr um, und eine Rolle, die nur den Namen wiederholt, entfällt.

## 0.2.0

- **Laden und los.** Mochi Squad gibt es als signiertes Disk-Image für Macs mit Apple-Chip und Intel; in „Programme“ ziehen und öffnen.
- **Updates eingebaut.** Die App sucht einmal am Tag nach neuen Versionen und installiert sie nach Rückfrage; „Nach Updates suchen …“ steht im App-Menü.
- **Einrichtung ohne Terminal.** Fehlen Apples Befehlszeilenwerkzeuge, installiert ein Klick sie, und die Einrichtung macht von selbst weiter.
- **Englisch zuerst.** Englisch ist jetzt die Hauptsprache; Deutsch wählst du bei der Einrichtung und in den Einstellungen.
- **Agenten sprechen deine Sprache.** Sie antworten in der Sprache, in der du ihnen schreibst, egal wie die Oberfläche eingestellt ist.
- **Telegram.** Schreib vom Handy mit deinem Koordinator, über deinen eigenen Bot.
- **WhatsApp.** Schreib mit deinem Koordinator über den Chat „Nachricht an mich selbst“ (inoffizielle Anbindung, siehe Hinweis bei der Einrichtung).
- **Neue Symbolleiste.** Neuer Agent, Prozesse, Konnektoren, Neuigkeiten, Rückmeldung und Einstellungen sitzen in einer Leiste links.
- **Chats lesen sich besser.** Listen mit sauberem Einzug, hervorgehobene Dateinamen, kürzere Zeilen.
- **Skills.** Bring deinen Agenten bei, wie du etwas haben willst: Skills, die schon auf deinem Mac liegen, mit einem Klick übernehmen oder einen Ordner oder eine .zip hineinziehen. Sie funktionieren für Claude- und Codex-Agenten.
- **Der ganze Computer.** Mit „Computer bedienen“ übernehmen Claude-Agenten jetzt den Bildschirm in jedem Programm, nicht nur Chrome; einmalige Hinweise des Clients lassen eine Sitzung nicht mehr warten.
- **Koordinator mit Codex.** Der Koordinator kann auch mit Codex laufen, ein Abo genügt also.
- **Verlässliche Routinen.** Probleme mit dem Zeitplan werden angezeigt, eine Routine läuft nie doppelt, und Codex-Läufe erscheinen im Chat des Agenten.
- **Korrekturen aus einer unabhängigen Prüfung.** Viele Verbesserungen bei Rechten, Datensicherheit und Zuverlässigkeit (siehe SECURITY.md).

## 0.1.0

- Geführtes Anlegen von Agenten: Name, Job, Aufgabe, Verhalten, Anbieter und Modell, Zugriff
- Eigene Mochi-Figuren mit Ohren, Mützen, Augen und Extras
- Drei Zugriffsstufen je Agent: nur lesen, im Projekt ändern, Vollzugriff
- Computer bedienen: Codex steuert Programme und Browser, Claude den Chrome-Browser
- Mehrere ChatGPT-Abos, je Agent wählbar
- Bilder und Dateien anhängen, mit Vorschau im Chat
- Nachrichten einsprechen, mit Pegelanzeige
- Team-Chat: Ohne Anrede antwortet der Koordinator, @alle spricht alle an
- Modell und Zugriff direkt im Infobereich umstellen, Sitzung per Klick neu starten
- Beim Schließen können Agenten im Hintergrund weiterlaufen
- Routinen mit Testlauf und Ablaufprotokoll
