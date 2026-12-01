import SwiftUI

/// The documentation inside the app: every part of Mochi Squad as a short page in plain words, laid out like a docs
/// site (an overview, a side bar by topic, one page per word). One place only, so nobody wonders why there are two.
struct Glossary: View {
    var close: () -> Void = {}

    struct Entry: Identifiable {
        let key: String
        let symbol: String
        let word: String
        /// The one sentence under the title (and on the overview card).
        let text: String
        /// A few plain sentences more.
        var about: String = ""
        /// Where to find it and how it goes.
        var steps: [String] = []
        /// Good to know.
        var tips: [String] = []
        /// Keys of words that belong with this one.
        var related: [String] = []
        var id: String { key }
    }

    struct Group: Identifiable {
        let title: String
        let entries: [Entry]
        var id: String { title }
    }

    static var groups: [Group] { [
        Group(title: t("The basics", "Die Grundlagen"), entries: [
            Entry(key: "squad", symbol: "person.3.fill", word: "Squad",
                  text: t("Your team for one project.", "Dein Team für ein Projekt."),
                  about: t("A squad is a team for one project, for example your online shop or your thesis. It has its own folder on your Mac. Everything its agents make is saved there.",
                           "Ein Squad ist ein Team für ein Projekt, zum Beispiel deinen Onlineshop oder deine Abschlussarbeit. Er hat einen eigenen Ordner auf deinem Mac. Alles, was seine Agenten machen, liegt dort."),
                  steps: [t("You choose the squad in the menu at the top of the chat list.", "Den Squad wählst du im Menü oben in der Chatliste."),
                          t("There you can also add a new squad.", "Dort legst du auch einen neuen Squad an."),
                          t("Every squad has its own coordinator and its own agents.", "Jeder Squad hat seinen eigenen Koordinator und seine eigenen Agenten.")],
                  tips: [t("One squad per project keeps things tidy: every team sees only its own files.", "Ein Squad pro Projekt hält Ordnung: Jedes Team sieht nur seine eigenen Dateien.")],
                  related: ["coordinator", "agent"]),
            Entry(key: "coordinator", symbol: "star.fill", word: t("Coordinator", "Koordinator"),
                  text: t("The one you talk to.", "Dein Ansprechpartner."),
                  about: t("Every squad has one coordinator. It knows what every agent is working on. You don't have to tell each agent what to do: tell the coordinator, and it passes the work on.",
                           "Jeder Squad hat einen Koordinator. Er weiß, woran jeder Agent gerade arbeitet. Du musst nicht jedem Agenten selbst sagen, was er tun soll: Sag es dem Koordinator, er verteilt die Arbeit."),
                  steps: [t("It is at the top of the chat list.", "Er steht oben in der Chatliste."),
                          t("Write to it what you need, in your own words.", "Schreib ihm, was du brauchst, in deinen eigenen Worten."),
                          t("If a job needs someone new, it creates the agent itself.", "Braucht eine Aufgabe jemand Neuen, legt er den Agenten selbst an.")],
                  tips: [t("You can rename it under Settings › General.", "Umbenennen kannst du ihn unter Einstellungen › Allgemein.")],
                  related: ["agent", "squad", "watcher"]),
            Entry(key: "agent", symbol: "person.fill", word: "Agent",
                  text: t("A team member with one job.", "Ein Teammitglied mit einer Aufgabe."),
                  about: t("An agent is a member of your squad with one job, such as research or code. It works with Claude Code or Codex and your own plan. Each agent has its own chat.",
                           "Ein Agent ist ein Mitglied deines Squads mit einer Aufgabe, zum Beispiel Recherche oder Code. Er arbeitet mit Claude Code oder Codex und deinem eigenen Abo. Jeder Agent hat seinen eigenen Chat."),
                  steps: [t("The + at the top of the left bar creates a new agent.", "Das + oben in der linken Leiste legt einen neuen Agenten an."),
                          t("A click on its name at the top of its chat opens its settings.", "Ein Klick auf seinen Namen oben im Chat öffnet seine Einstellungen."),
                          t("There you set its job, its model and its rights.", "Dort legst du seine Aufgabe, sein Modell und seine Rechte fest.")],
                  tips: [t("An agent you no longer need can be archived with a right-click in the chat list.", "Einen Agenten, den du nicht mehr brauchst, archivierst du per Rechtsklick in der Chatliste.")],
                  related: ["rights", "plan", "coordinator"]),
            Entry(key: "plan", symbol: "creditcard.fill", word: t("Plan", "Abo"),
                  text: t("Your agents work with your own Claude or ChatGPT plan.", "Deine Agenten arbeiten mit deinem eigenen Claude- oder ChatGPT-Abo."),
                  about: t("The agents' work runs on your own plan. You sign in inside Claude Code or Codex. Mochi Squad never sees or stores your password.",
                           "Die Arbeit der Agenten läuft über dein eigenes Abo. Angemeldet wird direkt in Claude Code oder Codex. Mochi Squad sieht und speichert dein Passwort nie."),
                  steps: [t("You sign in under Settings › Plans & programs.", "Angemeldet wird unter Einstellungen › Abos & Programme."),
                          t("You can add more than one plan.", "Du kannst mehrere Abos eintragen."),
                          t("For each agent you choose which plan it works with.", "Bei jedem Agenten wählst du, mit welchem Abo er arbeitet.")],
                  tips: [t("With several plans the work is spread, and one limit stops less.", "Mit mehreren Abos verteilt sich die Arbeit, und ein Limit bremst weniger.")],
                  related: ["planLimit", "agent"]),
            Entry(key: "planLimit", symbol: "gauge.with.dots.needle.50percent", word: t("Plan limit", "Abo-Limit"),
                  text: t("Every plan allows only so much work at a time.", "Jedes Abo erlaubt nur eine bestimmte Menge Arbeit."),
                  about: t("Claude and ChatGPT plans allow a certain amount of work in a period. When it is used up, an agent on that plan has to wait until the plan starts over, or another plan takes over.",
                           "Claude- und ChatGPT-Abos erlauben in einem Zeitraum eine bestimmte Menge Arbeit. Ist sie aufgebraucht, muss ein Agent mit diesem Abo warten, bis es neu beginnt, oder ein anderes Abo übernimmt."),
                  steps: [t("The round gauge at the bottom of the left bar shows how much is left.", "Die runde Anzeige unten in der linken Leiste zeigt, wie viel übrig ist."),
                          t("Under Settings › Plans & programs you choose what happens at the limit.", "Unter Einstellungen › Abos & Programme wählst du, was am Limit passiert."),
                          t("The choices are Ask me, Switch on its own and Wait.", "Zur Wahl stehen Fragen, Selbst wechseln und Warten.")],
                  related: ["plan"]),
        ]),
        Group(title: t("Safety", "Sicherheit"), entries: [
            Entry(key: "approval", symbol: "hand.raised.fill", word: t("Approval", "Freigabe"),
                  text: t("Before an important step, the agent asks you.", "Vor einem wichtigen Schritt fragt dich der Agent."),
                  about: t("Agents ask before important steps, for example deleting files. The card says in plain words what will happen. Nothing happens until you answer.",
                           "Agenten fragen vor wichtigen Schritten, zum Beispiel bevor sie Dateien löschen. Die Karte sagt in klaren Worten, was passiert. Bis du antwortest, passiert nichts."),
                  steps: [t("The question appears as a card in the chat.", "Die Frage erscheint als Karte im Chat."),
                          t("Everyday steps are one short line with Allow or No.", "Alltägliche Schritte sind eine kurze Zeile mit Erlauben oder Nein."),
                          t("You can also answer on the iPhone, in Telegram or in WhatsApp.", "Antworten kannst du auch auf dem iPhone, in Telegram oder in WhatsApp.")],
                  tips: [t("Agents with full access do not ask.", "Agenten mit Vollzugriff fragen nicht.")],
                  related: ["rights", "iphone"]),
            Entry(key: "rights", symbol: "lock.fill", word: t("Rights", "Rechte"),
                  text: t("How much an agent may do on your Mac.", "Wie viel ein Agent auf deinem Mac darf."),
                  about: t("Each agent has one of three levels. It decides what the agent may read and change. Most agents need only the middle one.",
                           "Jeder Agent hat eine von drei Stufen. Sie bestimmt, was er lesen und ändern darf. Die meisten Agenten brauchen nur die mittlere."),
                  steps: [t("“Look only” reads but changes nothing.", "„Nur anschauen“ liest, ändert aber nichts."),
                          t("“Work in its folder” changes files only in the squad's folder.", "„Im Squad-Ordner arbeiten“ ändert Dateien nur im Ordner des Squads."),
                          t("“Full access” may do anything on this Mac.", "„Vollzugriff“ darf alles auf diesem Mac."),
                          t("You change it in the agent's settings under Rights.", "Ändern kannst du das in den Einstellungen des Agenten unter Rechte.")],
                  tips: [t("Give full access only to agents you trust completely.", "Gib Vollzugriff nur Agenten, denen du voll vertraust.")],
                  related: ["approval", "agent"]),
        ]),
        Group(title: t("Working together", "Zusammenarbeiten"), entries: [
            Entry(key: "routine", symbol: "clock.arrow.circlepath", word: t("Routine", "Routine"),
                  text: t("A task that runs by itself at set times.", "Eine Aufgabe, die zu festen Zeiten von selbst läuft."),
                  about: t("A routine repeats a task on a schedule, for example a report every Monday morning. The agent does it without you having to write.",
                           "Eine Routine wiederholt eine Aufgabe nach Plan, zum Beispiel einen Bericht jeden Montagmorgen. Der Agent erledigt sie, ohne dass du schreiben musst."),
                  steps: [t("A task from the chat can be saved as a routine.", "Eine Aufgabe aus dem Chat kannst du als Routine speichern."),
                          t("You choose when it runs.", "Du legst fest, wann sie läuft.")],
                  tips: [t("Routines never operate the screen. Steps that need it stay with you, and the routine says so.", "Routinen bedienen nie den Bildschirm. Schritte, die das brauchen, bleiben bei dir, und die Routine sagt das.")],
                  related: ["showMe", "runningTasks"]),
            Entry(key: "skills", symbol: "graduationcap.fill", word: "Skills",
                  text: t("Extra abilities for your agents.", "Zusätzliche Fähigkeiten für deine Agenten."),
                  about: t("A skill is a small package of know-how, for example how to edit a video or read a PDF. Agents use it when a task needs it.",
                           "Ein Skill ist ein kleines Paket Wissen, zum Beispiel wie man ein Video schneidet oder ein PDF liest. Agenten nutzen ihn, wenn eine Aufgabe ihn braucht."),
                  steps: [t("Open Tools › Skills in the left bar.", "Öffne Werkzeuge › Skills in der linken Leiste."),
                          t("There you add skills or remove them.", "Dort fügst du Skills hinzu oder entfernst sie."),
                          t("Your agents use a skill by themselves when it fits.", "Deine Agenten nutzen einen Skill von selbst, wenn er passt.")],
                  related: ["showMe", "agent"]),
            Entry(key: "showMe", symbol: "hand.point.up.left.fill", word: t("Show me", "Zeig's mir"),
                  text: t("Show a task once, and your Mochi can do it alone.", "Zeig eine Aufgabe einmal, und dein Mochi kann sie allein."),
                  about: t("Some tasks are easier to show than to explain. You do it once on your Mac while your Mochi watches. It writes the steps down and keeps them as a skill.",
                           "Manche Aufgaben zeigt man leichter, als man sie erklärt. Du machst sie einmal am Mac, dein Mochi schaut zu. Er schreibt die Schritte auf und behält sie als Skill."),
                  steps: [t("Press “Show me” at the top right of an agent's chat.", "Drück oben rechts im Chat eines Agenten auf „Zeig's mir“."),
                          t("Do the task as always, then press Done.", "Mach die Aufgabe wie immer und drück dann auf „Fertig“."),
                          t("You see every picture before anything is sent.", "Du siehst jedes Bild, bevor etwas gesendet wird.")],
                  tips: [t("Password fields, password apps and the keychain are never recorded.", "Passwortfelder, Passwort-Apps und der Schlüsselbund werden nie aufgenommen."),
                         t("After a trial that worked, you can make it a routine.", "Nach einem Probelauf, der geklappt hat, kannst du daraus eine Routine machen.")],
                  related: ["skills", "routine"]),
            Entry(key: "whiteboard", symbol: "rectangle.split.2x1.fill", word: "Whiteboard",
                  text: t("A board beside the chat that the agent draws on.", "Eine Tafel neben dem Chat, auf der der Agent zeichnet."),
                  about: t("Sometimes a picture says more than a long answer. On the whiteboard the agent draws mind maps, plans, steps or charts while you talk.",
                           "Manchmal sagt ein Bild mehr als eine lange Antwort. Auf dem Whiteboard zeichnet der Agent Mindmaps, Pläne, Schritte oder Diagramme, während ihr redet."),
                  steps: [t("Press the whiteboard button at the top right of a chat.", "Drück oben rechts im Chat auf den Whiteboard-Knopf."),
                          t("Or write: “Make me a whiteboard about …”", "Oder schreib: „Mach mir ein Whiteboard zu …“"),
                          t("Drag the dot on a card's edge to connect two cards.", "Zieh den Punkt am Rand einer Karte, um zwei Karten zu verbinden.")],
                  tips: [t("Every board is saved as a file in the squad's folder.", "Jede Tafel wird als Datei im Ordner des Squads gespeichert.")],
                  related: ["library", "agent"]),
            Entry(key: "watcher", symbol: "eye.fill", word: t("Watcher", "Beobachter"),
                  text: t("Mochi keeps an eye on something for you.", "Mochi passt für dich auf etwas auf."),
                  about: t("A watcher checks something at regular times, for example whether a price drops. It reports only when it happens.",
                           "Ein Beobachter prüft regelmäßig etwas, zum Beispiel ob ein Preis fällt. Er meldet sich nur, wenn es passiert."),
                  steps: [t("Ask your coordinator to keep an eye on something.", "Bitte deinen Koordinator, auf etwas aufzupassen."),
                          t("It suggests a watcher in one sentence. You say Start or No.", "Er schlägt einen Beobachter in einem Satz vor. Du sagst Start oder Nein."),
                          t("All watchers are under Tools › Watchers.", "Alle Beobachter findest du unter Werkzeuge › Beobachter.")],
                  tips: [t("It checks at most every 15 minutes and stays quiet at night.", "Er prüft höchstens alle 15 Minuten und ist nachts still.")],
                  related: ["coordinator", "routine"]),
            Entry(key: "runningTasks", symbol: "waveform.path.ecg", word: t("Running tasks", "Laufende Aufgaben"),
                  text: t("Which Mochi is working on what right now.", "Welcher Mochi gerade woran arbeitet."),
                  about: t("When several Mochis work at once, this page shows all of them in one place.",
                           "Arbeiten mehrere Mochis gleichzeitig, zeigt diese Seite alle an einem Ort."),
                  steps: [t("The button with the pulse line in the left bar opens it.", "Der Knopf mit der Pulslinie in der linken Leiste öffnet sie."),
                          t("A click on a task opens its chat.", "Ein Klick auf eine Aufgabe öffnet ihren Chat.")],
                  related: ["routine"]),
            Entry(key: "library", symbol: "books.vertical.fill", word: t("Library", "Bibliothek"),
                  text: t("Every file an agent made.", "Alle Dateien, die ein Agent gemacht hat."),
                  about: t("Agents make files: texts, pictures, tables. The library gathers every file one agent made, so you don't have to search your folders.",
                           "Agenten machen Dateien: Texte, Bilder, Tabellen. Die Bibliothek sammelt alle Dateien eines Agenten, damit du nicht in Ordnern suchen musst."),
                  steps: [t("Open the right column of a chat with the chip button at the top right.", "Öffne die rechte Spalte eines Chats mit dem Chip-Knopf oben rechts."),
                          t("Choose “Library” at its top.", "Wähle oben „Bibliothek“."),
                          t("A click opens the file.", "Ein Klick öffnet die Datei.")],
                  related: ["whiteboard"]),
        ]),
        Group(title: t("Memory", "Gedächtnis"), entries: [
            Entry(key: "memory", symbol: "brain", word: "Mochi Memory",
                  text: t("What your agents remember, as notes in folders.", "Was sich deine Agenten merken, als Notizen in Ordnern."),
                  about: t("Mochi Memory keeps what matters as notes, for example how you like your answers or what was decided. Every agent of the squad reads it. You can read and change every line.",
                           "Mochi Memory hält fest, was wichtig ist, als Notizen, zum Beispiel wie du Antworten magst oder was entschieden wurde. Jeder Agent des Squads liest es. Du kannst jede Zeile lesen und ändern."),
                  steps: [t("Open Tools › Mochi Memory in the left bar.", "Öffne Werkzeuge › Mochi Memory in der linken Leiste."),
                          t("The folders are on the left, the open note in the middle.", "Links siehst du die Ordner, in der Mitte die offene Notiz."),
                          t("Agents write into it themselves.", "Agenten schreiben selbst hinein.")],
                  tips: [t("Every note keeps its older versions, so any change can be taken back.", "Jede Notiz behält ihre alten Versionen, so lässt sich jede Änderung zurücknehmen."),
                         t("Lines that look like a password are removed by themselves.", "Zeilen, die wie ein Passwort aussehen, werden von selbst entfernt.")],
                  related: ["link", "net", "dailyNote"]),
            Entry(key: "link", symbol: "link", word: "Link",
                  text: t("A connection from one note to another.", "Eine Verbindung von einer Notiz zur anderen."),
                  about: t("Links connect notes, like on a website. You write a note's name in double square brackets, like [[Shop]]. That way agents find what belongs together.",
                           "Links verbinden Notizen, wie auf einer Webseite. Du schreibst den Namen einer Notiz in doppelte eckige Klammern, wie [[Shop]]. So finden Agenten, was zusammengehört."),
                  steps: [t("Type [[ and choose a note from the list.", "Tipp [[ und wähl eine Notiz aus der Liste."),
                          t("A click on a link opens that note.", "Ein Klick auf einen Link öffnet diese Notiz."),
                          t("At the foot of a note you see which notes link to it.", "Unten an einer Notiz siehst du, welche Notizen auf sie verlinken.")],
                  tips: [t("If you rename a note, every link to it changes too.", "Benennst du eine Notiz um, ändern sich alle Links mit.")],
                  related: ["memory", "net"]),
            Entry(key: "net", symbol: "circle.hexagongrid.fill", word: t("Net", "Netz"),
                  text: t("A map of all your notes.", "Eine Karte aller deiner Notizen."),
                  about: t("Every note is a dot, every link a line. Notes that belong together sit close. You see at a glance what is connected.",
                           "Jede Notiz ist ein Punkt, jeder Link eine Linie. Was zusammengehört, liegt nah beieinander. So siehst du auf einen Blick, was verbunden ist."),
                  steps: [t("Switch to “Net” at the top of the memory page.", "Schalte oben auf der Gedächtnis-Seite auf „Netz“."),
                          t("A click on a dot opens the note.", "Ein Klick auf einen Punkt öffnet die Notiz.")],
                  tips: [t("Every squad has its own colour.", "Jeder Squad hat seine eigene Farbe.")],
                  related: ["link", "memory"]),
            Entry(key: "dailyNote", symbol: "calendar", word: t("Daily note", "Tagesnotiz"),
                  text: t("One note per day about what happened.", "Eine Notiz pro Tag darüber, was passiert ist."),
                  about: t("The daily note is like a diary for your squads. Agents write into it what they did. An overview is on top, the details below.",
                           "Die Tagesnotiz ist wie ein Tagebuch für deine Squads. Agenten schreiben hinein, was sie getan haben. Oben steht eine Übersicht, darunter die Details."),
                  steps: [t("“Today” at the top of the memory page opens it.", "„Heute“ oben auf der Gedächtnis-Seite öffnet sie.")],
                  tips: [t("Daily notes are sorted by month in the folder “01 Tagesnotizen”.", "Tagesnotizen liegen nach Monaten sortiert im Ordner „01 Tagesnotizen“.")],
                  related: ["memory"]),
        ]),
        Group(title: t("On the go", "Unterwegs"), entries: [
            Entry(key: "iphone", symbol: "iphone", word: t("iPhone app", "iPhone-App"),
                  text: t("Reach your Mac from anywhere.", "Erreich deinen Mac von überall."),
                  about: t("With the Mochi app you write, talk or send photos to your coordinator. Your Mac does the work, and the answers come back to the phone.",
                           "Mit der Mochi-App schreibst du deinem Koordinator, sprichst mit ihm oder schickst Fotos. Dein Mac erledigt die Arbeit, die Antworten kommen aufs Handy."),
                  steps: [t("Go to Settings › Phone & messengers.", "Geh zu Einstellungen › Handy & Messenger."),
                          t("Press Set up next to the Mochi app for iPhone and follow the steps.", "Drück neben der Mochi-App für iPhone auf „Einrichten“ und folge den Schritten.")],
                  tips: [t("Your Mac has to be on for the agents to work.", "Dein Mac muss an sein, damit die Agenten arbeiten.")],
                  related: ["messengers", "approval"]),
            Entry(key: "messengers", symbol: "paperplane.fill", word: "Telegram & WhatsApp",
                  text: t("Your coordinator in the messenger you already use.", "Dein Koordinator im Messenger, den du schon nutzt."),
                  about: t("If you would rather not install an app, use Telegram or WhatsApp. You write to your coordinator like to a person, also with voice messages and files.",
                           "Willst du keine App installieren, nimm Telegram oder WhatsApp. Du schreibst deinem Koordinator wie einem Menschen, auch mit Sprachnachrichten und Dateien."),
                  steps: [t("Go to Settings › Phone & messengers.", "Geh zu Einstellungen › Handy & Messenger."),
                          t("Press Set up next to Telegram or WhatsApp.", "Drück neben Telegram oder WhatsApp auf „Einrichten“.")],
                  tips: [t("Voice messages are turned into text on your Mac.", "Sprachnachrichten werden auf deinem Mac in Text umgewandelt."),
                         t("Everyday approvals come there too.", "Alltägliche Freigaben kommen auch dort an.")],
                  related: ["iphone", "approval"]),
            Entry(key: "services", symbol: "puzzlepiece.extension.fill", word: t("Connected services", "Verbundene Dienste"),
                  text: t("Calendar, e-mail and more for your agents.", "Kalender, E-Mail und mehr für deine Agenten."),
                  about: t("Connected services let agents use your calendar, e-mail and other tools. Each one stays off until you connect it.",
                           "Verbundene Dienste lassen Agenten deinen Kalender, deine E-Mails und andere Werkzeuge nutzen. Jeder bleibt aus, bis du ihn verbindest."),
                  steps: [t("Open Tools › Connected services in the left bar.", "Öffne Werkzeuge › Verbundene Dienste in der linken Leiste."),
                          t("Connect only what you want your agents to use.", "Verbinde nur, was deine Agenten nutzen sollen.")],
                  related: ["skills"]),
            Entry(key: "marketplace", symbol: "storefront.fill", word: "Marketplace",
                  text: t("Ready-made squads. Coming soon.", "Fertige Squads. Kommt bald."),
                  about: t("Soon you will find whole teams here, each made for one job and checked by the Mochi Squad team. One click, and the team is in your app.",
                           "Bald findest du hier ganze Teams, jedes für eine Aufgabe gemacht und vom Mochi-Squad-Team geprüft. Ein Klick, und das Team ist in deiner App."),
                  steps: [t("The shop button in the left bar opens it.", "Der Laden-Knopf in der linken Leiste öffnet ihn."),
                          t("Until then, you put your squad together yourself.", "Bis dahin stellst du deinen Squad selbst zusammen.")],
                  related: ["squad"]),
        ]),
    ] }

    /// Every entry, flat (the tests read these).
    static var entries: [Entry] { groups.flatMap(\.entries) }

    /// The open page; "" is the overview.
    @State private var page = ""
    @State private var query = ""
    @State private var folded = Set<String>()
    @FocusState private var searchFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            PageHeader(symbol: "book.closed.fill", title: t("Documentation", "Dokumentation"),
                       close: close, closeHelp: t("Back to the chat", "Zurück zum Chat")) {
                PageSearchField(prompt: t("Search", "Suchen"), text: $query, width: 240, focus: $searchFocused)
            }
            Rectangle().fill(Desk.rule).frame(height: 1)
            HStack(spacing: 0) {
                sidebar.frame(width: 250)
                Rectangle().fill(Desk.rule).frame(width: 1)
                SwiftUI.Group {
                    if !query.trimmingCharacters(in: .whitespaces).isEmpty {
                        results
                    } else if let entry = Self.entries.first(where: { $0.key == page }) {
                        article(entry).id(entry.key).transition(.opacity)
                    } else {
                        overview
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onAppear { foldAll(except: Self.groups.first?.title) }
        .background { Button("") { searchFocused = true }.keyboardShortcut("f").opacity(0).allowsHitTesting(false) }
    }

    private func group(of key: String) -> String? { Self.groups.first { $0.entries.contains { $0.key == key } }?.title }

    private func open(_ key: String) {
        query = ""
        withAnimation(.easeOut(duration: 0.15)) { page = key }
        // Only the topic being read stays unfolded in the side bar.
        if let title = group(of: key) { withAnimation(.easeInOut(duration: 0.18)) { foldAll(except: title) } }
    }

    private func foldAll(except title: String?) { folded = Set(Self.groups.map(\.title).filter { $0 != title }) }

    // MARK: Side bar

    private var sidebar: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                row(t("Overview", "Übersicht"), symbol: "square.grid.2x2", chosen: page.isEmpty && query.isEmpty) {
                    query = ""; withAnimation(.easeOut(duration: 0.15)) { page = "" }
                }
                .padding(.bottom, 8)
                ForEach(Self.groups) { group in
                    let isOpen = !folded.contains(group.title)
                    VStack(alignment: .leading, spacing: 1) {
                        Button {
                            withAnimation(.easeInOut(duration: 0.18)) { if isOpen { folded.insert(group.title) } else { folded.remove(group.title) } }
                        } label: {
                            HStack(spacing: 6) {
                                Text(group.title).font(.system(size: 11.5, weight: .semibold)).foregroundStyle(Desk.faint)
                                Spacer(minLength: 0)
                                Image(systemName: "chevron.right").font(.system(size: 9, weight: .bold)).foregroundStyle(Desk.faint)
                                    .rotationEffect(.degrees(isOpen ? 90 : 0))
                            }
                            .padding(.horizontal, 12).frame(height: 26).contentShape(Rectangle())
                        }
                        .buttonStyle(.press)
                        if isOpen {
                            ForEach(group.entries) { entry in
                                row(entry.word, symbol: entry.symbol, chosen: entry.key == page && query.isEmpty) { open(entry.key) }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 18)
        }
    }

    private func row(_ title: String, symbol: String, chosen: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 9) {
                Image(systemName: symbol).font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(chosen ? Desk.accent : Desk.faint).frame(width: 18)
                Text(title).font(.system(size: 13, weight: chosen ? .semibold : .regular))
                    .foregroundStyle(chosen ? Desk.text : Desk.dim).lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12).frame(height: 30)
            .background(chosen ? Desk.selected : .clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
    }

    // MARK: Overview

    private var overview: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 36) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(t("Documentation", "Dokumentation")).font(.system(size: 30, weight: .bold))
                    Text(t("Everything about Mochi Squad, explained step by step.", "Alles über Mochi Squad, Schritt für Schritt erklärt."))
                        .font(.system(size: 16)).foregroundStyle(Desk.dim)
                }
                ForEach(Self.groups) { group in
                    VStack(alignment: .leading, spacing: 12) {
                        Text(group.title).font(.system(size: 19, weight: .bold))
                        cards(group.entries)
                    }
                }
            }
            .frame(maxWidth: 820, alignment: .leading)
            .padding(.horizontal, 48).padding(.top, 40).padding(.bottom, 56)
            .frame(maxWidth: .infinity)
        }
    }

    private func cards(_ entries: [Entry]) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 230), spacing: 12)], alignment: .leading, spacing: 12) {
            ForEach(entries) { entry in
                Button { open(entry.key) } label: {
                    VStack(alignment: .leading, spacing: 10) {
                        Image(systemName: entry.symbol).font(.system(size: 13, weight: .semibold)).foregroundStyle(Desk.accent)
                            .frame(width: 30, height: 30).background(Desk.accent.opacity(0.13), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(entry.word).font(.system(size: 14, weight: .semibold)).foregroundStyle(Desk.text)
                            Text(entry.text).font(.system(size: 12.5)).foregroundStyle(Desk.dim).lineSpacing(2).lineLimit(2)
                                .multilineTextAlignment(.leading)
                        }
                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
                    .padding(16)
                    .background(Desk.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Desk.edge) }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.press)
            }
        }
    }

    // MARK: Search

    private var results: some View {
        let words = query.lowercased().split(separator: " ").map(String.init)
        let hits = Self.entries.filter { entry in
            let all = ([entry.word, entry.text, entry.about] + entry.steps + entry.tips).joined(separator: " ").lowercased()
            return words.allSatisfy { all.contains($0) }
        }
        // Words whose name matches come first.
        let sorted = hits.filter { entry in words.allSatisfy { entry.word.lowercased().contains($0) } }
            + hits.filter { entry in !words.allSatisfy { entry.word.lowercased().contains($0) } }
        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(sorted.isEmpty ? t("Nothing found. Try another word.", "Nichts gefunden. Versuch ein anderes Wort.")
                                    : t("\(sorted.count) results", "\(sorted.count) Treffer"))
                    .font(.system(size: 13)).foregroundStyle(Desk.dim)
                cards(sorted)
            }
            .frame(maxWidth: 820, alignment: .leading)
            .padding(.horizontal, 48).padding(.vertical, 36)
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: One page

    private func article(_ entry: Entry) -> some View {
        let all = Self.entries
        let index = all.firstIndex { $0.key == entry.key } ?? 0
        return ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                VStack(alignment: .leading, spacing: 12) {
                    if let title = group(of: entry.key) { Text(title).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(Desk.accent) }
                    HStack(spacing: 14) {
                        Image(systemName: entry.symbol).font(.system(size: 19, weight: .semibold)).foregroundStyle(Desk.accent)
                            .frame(width: 46, height: 46).background(Desk.accent.opacity(0.13), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                        Text(entry.word).font(.system(size: 30, weight: .bold))
                    }
                    Text(entry.text).font(.system(size: 16)).foregroundStyle(Desk.dim).lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                    if !entry.about.isEmpty {
                        Text(entry.about).font(.system(size: 14.5)).foregroundStyle(Desk.text.opacity(0.86)).lineSpacing(5)
                            .fixedSize(horizontal: false, vertical: true).padding(.top, 6)
                    }
                }
                if !entry.steps.isEmpty {
                    section(t("How it works", "So geht's")) {
                        VStack(spacing: 0) {
                            ForEach(Array(entry.steps.enumerated()), id: \.offset) { number, step in
                                HStack(alignment: .firstTextBaseline, spacing: 14) {
                                    Text("\(number + 1)").font(.system(size: 12, weight: .bold).monospacedDigit()).foregroundStyle(Desk.accent)
                                        .frame(width: 22, height: 22).background(Desk.accent.opacity(0.13), in: Circle())
                                        .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 4 }
                                    Text(step).font(.system(size: 14)).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                                    Spacer(minLength: 0)
                                }
                                .padding(.vertical, 13)
                                if number < entry.steps.count - 1 { Rectangle().fill(Desk.rule).frame(height: 1).padding(.leading, 36) }
                            }
                        }
                        .padding(.horizontal, 16)
                        .background(Desk.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Desk.edge) }
                    }
                }
                if !entry.tips.isEmpty {
                    section(t("Good to know", "Gut zu wissen")) {
                        VStack(alignment: .leading, spacing: 10) {
                            ForEach(Array(entry.tips.enumerated()), id: \.offset) { _, tip in
                                HStack(alignment: .firstTextBaseline, spacing: 10) {
                                    Image(systemName: "lightbulb.fill").font(.system(size: 12)).foregroundStyle(Desk.accent)
                                    Text(tip).font(.system(size: 14)).foregroundStyle(Desk.text.opacity(0.88)).lineSpacing(3)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Spacer(minLength: 0)
                                }
                            }
                        }
                        .padding(16)
                        .background(Desk.accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Desk.accent.opacity(0.2)) }
                    }
                }
                let related = entry.related.compactMap { key in all.first { $0.key == key } }
                if !related.isEmpty {
                    section(t("Goes with", "Passt dazu")) {
                        FlowRow(spacing: 8) {
                            ForEach(related) { other in
                                Button { open(other.key) } label: {
                                    HStack(spacing: 7) {
                                        Image(systemName: other.symbol).font(.system(size: 11, weight: .semibold)).foregroundStyle(Desk.accent)
                                        Text(other.word).font(.system(size: 13, weight: .medium))
                                    }
                                    .padding(.horizontal, 12).frame(height: 30)
                                    .background(Desk.card, in: Capsule())
                                    .overlay { Capsule().strokeBorder(Desk.edge) }
                                    .contentShape(Capsule())
                                }
                                .buttonStyle(.press)
                            }
                        }
                    }
                }
                HStack(spacing: 12) {
                    if index > 0 { pager(all[index - 1], label: t("Previous", "Zurück"), leading: true) } else { Color.clear.frame(maxWidth: .infinity, maxHeight: 1) }
                    if index < all.count - 1 { pager(all[index + 1], label: t("Next", "Weiter"), leading: false) } else { Color.clear.frame(maxWidth: .infinity, maxHeight: 1) }
                }
                .padding(.top, 8)
            }
            .textSelection(.enabled)
            .frame(maxWidth: 620, alignment: .leading)
            .padding(.horizontal, 48).padding(.top, 40).padding(.bottom, 56)
            .frame(maxWidth: .infinity)
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.system(size: 13, weight: .semibold)).foregroundStyle(Desk.dim).padding(.leading, 2)
            content()
        }
    }

    private func pager(_ target: Entry, label: String, leading: Bool) -> some View {
        Button { open(target.key) } label: {
            VStack(alignment: leading ? .leading : .trailing, spacing: 4) {
                Text(label).font(.system(size: 11.5)).foregroundStyle(Desk.faint)
                HStack(spacing: 5) {
                    if leading { Image(systemName: "chevron.left").font(.system(size: 10, weight: .semibold)) }
                    Text(target.word).font(.system(size: 14, weight: .semibold)).lineLimit(1)
                    if !leading { Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold)) }
                }
                .foregroundStyle(Desk.text)
            }
            .frame(maxWidth: .infinity, alignment: leading ? .leading : .trailing)
            .padding(.horizontal, 16).padding(.vertical, 12)
            .background(Desk.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Desk.edge) }
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
    }
}
