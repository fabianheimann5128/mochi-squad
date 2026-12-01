import AppKit
import SwiftUI

/// The glossary: a page of its own with two views, both laid out the same way (an index on the left, the content on
/// the right). "Simply explained" says every word of Mochi Squad in plain sentences, with where to find it, without
/// sending anyone into the documentation. "Documentation" is the full documentation of mochi-squad.com, bundled
/// (DocsLibrary), so it reads exactly like the website.
struct Glossary: View {
    var close: () -> Void = {}
    /// Opens straight at the documentation (the coordinator may ask for it).
    var startInDocs = false

    enum Mode: Hashable { case simple, docs }

    struct Entry: Identifiable {
        let key: String
        let symbol: String
        let word: String
        let text: String
        /// Where to find it and how it goes, a few short sentences.
        var steps: [String] = []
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
                  text: t("Your team for one project. Every squad has its own folder where its work is saved.",
                          "Dein Team für ein Projekt. Jeder Squad hat einen eigenen Ordner, in dem seine Arbeit liegt."),
                  steps: [t("You choose the squad in the menu at the top of the chat list.", "Den Squad wählst du im Menü oben in der Chatliste."),
                          t("There you can also add a new squad.", "Dort legst du auch einen neuen Squad an."),
                          t("Every squad has its own coordinator and its own agents.", "Jeder Squad hat seinen eigenen Koordinator und seine eigenen Agenten.")],
                  related: ["coordinator", "agent"]),
            Entry(key: "coordinator", symbol: "star.fill", word: t("Coordinator", "Koordinator"),
                  text: t("The one you talk to. Tell it what you need. It hires agents and hands out the work.",
                          "Dein Ansprechpartner. Sag ihm, was du brauchst. Er stellt Agenten an und verteilt die Arbeit."),
                  steps: [t("It is at the top of the chat list.", "Er steht oben in der Chatliste."),
                          t("Just write to it what you need, in your own words.", "Schreib ihm einfach, was du brauchst, in deinen eigenen Worten."),
                          t("If a job needs someone new, it creates the agent itself.", "Braucht eine Aufgabe jemand Neuen, legt er den Agenten selbst an.")],
                  related: ["agent", "squad", "watcher"]),
            Entry(key: "agent", symbol: "person.fill", word: "Agent",
                  text: t("A team member with one job, such as research or code. It runs on Claude Code or Codex.",
                          "Ein Teammitglied mit einer Aufgabe, zum Beispiel Recherche oder Code. Es läuft mit Claude Code oder Codex."),
                  steps: [t("The + at the top of the left bar creates a new agent.", "Das + oben in der linken Leiste legt einen neuen Agenten an."),
                          t("A click on its name at the top of its chat opens its settings.", "Ein Klick auf seinen Namen oben im Chat öffnet seine Einstellungen."),
                          t("There you set its job, its model and its rights.", "Dort legst du seine Aufgabe, sein Modell und seine Rechte fest.")],
                  related: ["rights", "plan", "coordinator"]),
            Entry(key: "plan", symbol: "creditcard.fill", word: t("Plan", "Abo"),
                  text: t("Your agents work with your own Claude or ChatGPT plan. Mochi Squad stores no passwords.",
                          "Deine Agenten arbeiten mit deinem eigenen Claude- oder ChatGPT-Abo. Mochi Squad speichert keine Passwörter."),
                  steps: [t("You sign in under Settings › Plans & programs.", "Angemeldet wird unter Einstellungen › Abos & Programme."),
                          t("You can add more than one plan.", "Du kannst mehrere Abos eintragen."),
                          t("For each agent you choose which plan it works with.", "Bei jedem Agenten wählst du, mit welchem Abo er arbeitet.")],
                  related: ["planLimit", "agent"]),
            Entry(key: "planLimit", symbol: "gauge.with.dots.needle.50percent", word: t("Plan limit", "Abo-Limit"),
                  text: t("Every plan allows only so much work at a time. The round gauge in the left bar shows how much is left.",
                          "Jedes Abo erlaubt nur eine bestimmte Menge Arbeit. Die runde Anzeige in der linken Leiste zeigt, wie viel übrig ist."),
                  steps: [t("The gauge sits at the bottom of the left bar.", "Die Anzeige sitzt unten in der linken Leiste."),
                          t("When a plan is used up, another plan of yours can take over.", "Ist ein Abo aufgebraucht, kann ein anderes Abo von dir übernehmen."),
                          t("You choose what happens under Settings › Plans & programs.", "Was dann passiert, wählst du unter Einstellungen › Abos & Programme.")],
                  related: ["plan"]),
        ]),
        Group(title: t("Safety", "Sicherheit"), entries: [
            Entry(key: "approval", symbol: "hand.raised.fill", word: t("Approval", "Freigabe"),
                  text: t("Before an agent does something important, it asks you. You see in plain words what will happen and say yes or no.",
                          "Bevor ein Agent etwas Wichtiges tut, fragt er dich. Du siehst in klaren Worten, was passiert, und sagst Ja oder Nein."),
                  steps: [t("The question appears as a card in the chat.", "Die Frage erscheint als Karte im Chat."),
                          t("Everyday steps are one short line with Allow or No.", "Alltägliche Schritte sind eine kurze Zeile mit Erlauben oder Nein."),
                          t("You can also answer on the iPhone, in Telegram or in WhatsApp.", "Antworten kannst du auch auf dem iPhone, in Telegram oder in WhatsApp.")],
                  related: ["rights", "iphone"]),
            Entry(key: "rights", symbol: "lock.fill", word: t("Rights", "Rechte"),
                  text: t("How much an agent may do. Most agents need only “Work in its folder”.",
                          "Wie viel ein Agent darf. Die meisten Agenten brauchen nur „Im Squad-Ordner arbeiten“."),
                  steps: [t("“Look only” reads but changes nothing.", "„Nur anschauen“ liest, ändert aber nichts."),
                          t("“Work in its folder” changes files only in the squad's folder.", "„Im Squad-Ordner arbeiten“ ändert Dateien nur im Ordner des Squads."),
                          t("“Full access” may do anything on this Mac. Use it only for agents you trust completely.", "„Vollzugriff“ darf alles auf diesem Mac. Nur für Agenten, denen du voll vertraust."),
                          t("You change it in the agent's settings under Rights.", "Ändern kannst du das in den Einstellungen des Agenten unter Rechte.")],
                  related: ["approval", "agent"]),
        ]),
        Group(title: t("Working together", "Zusammenarbeiten"), entries: [
            Entry(key: "routine", symbol: "clock.arrow.circlepath", word: t("Routine", "Routine"),
                  text: t("A task an agent does by itself at set times, for example every Monday morning.",
                          "Eine Aufgabe, die ein Agent zu festen Zeiten von selbst erledigt, zum Beispiel jeden Montagmorgen."),
                  steps: [t("A task from the chat can be saved as a routine.", "Eine Aufgabe aus dem Chat kannst du als Routine speichern."),
                          t("You choose when it runs.", "Du legst fest, wann sie läuft."),
                          t("It runs without you, but never operates the screen.", "Sie läuft ohne dich, bedient aber nie den Bildschirm.")],
                  related: ["showMe", "runningTasks"]),
            Entry(key: "skills", symbol: "graduationcap.fill", word: "Skills",
                  text: t("Extra abilities your agents can use, for example editing videos or reading PDFs.",
                          "Zusätzliche Fähigkeiten, die deine Agenten nutzen können, zum Beispiel Videos schneiden oder PDFs lesen."),
                  steps: [t("Open Tools › Skills in the left bar.", "Öffne Werkzeuge › Skills in der linken Leiste."),
                          t("There you add skills or remove them.", "Dort fügst du Skills hinzu oder entfernst sie."),
                          t("Your agents use a skill by themselves when it fits.", "Deine Agenten nutzen einen Skill von selbst, wenn er passt.")],
                  related: ["showMe", "agent"]),
            Entry(key: "showMe", symbol: "hand.point.up.left.fill", word: t("Show me", "Zeig's mir"),
                  text: t("You do a task once on your Mac while your Mochi watches. Afterwards it can do the task alone.",
                          "Du machst eine Aufgabe einmal am Mac vor, dein Mochi schaut zu. Danach kann er sie allein."),
                  steps: [t("Press “Show me” at the top right of an agent's chat.", "Drück oben rechts im Chat eines Agenten auf „Zeig's mir“."),
                          t("Do the task as always, then press Done.", "Mach die Aufgabe wie immer und drück dann auf „Fertig“."),
                          t("You see every picture before anything is sent. Password fields are never recorded.", "Du siehst jedes Bild, bevor etwas gesendet wird. Passwortfelder werden nie aufgenommen.")],
                  related: ["skills", "routine"]),
            Entry(key: "whiteboard", symbol: "rectangle.split.2x1.fill", word: "Whiteboard",
                  text: t("A board beside the chat. The agent draws on it while you talk, for example a mind map or a plan.",
                          "Eine Tafel neben dem Chat. Der Agent zeichnet darauf, während ihr redet, zum Beispiel eine Mindmap oder einen Plan."),
                  steps: [t("Press the whiteboard button at the top right of a chat.", "Drück oben rechts im Chat auf den Whiteboard-Knopf."),
                          t("Or write: “Make me a whiteboard about …”", "Oder schreib: „Mach mir ein Whiteboard zu …“"),
                          t("Drag the dot on a card's edge to connect two cards.", "Zieh den Punkt am Rand einer Karte, um zwei Karten zu verbinden.")],
                  related: ["library", "agent"]),
            Entry(key: "watcher", symbol: "eye.fill", word: t("Watcher", "Beobachter"),
                  text: t("Mochi checks something for you at regular times and tells you only when it happens.",
                          "Mochi prüft regelmäßig etwas für dich und meldet sich nur, wenn es passiert."),
                  steps: [t("Ask your coordinator to keep an eye on something.", "Bitte deinen Koordinator, auf etwas aufzupassen."),
                          t("It suggests a watcher in one sentence. You say Start or No.", "Er schlägt einen Beobachter in einem Satz vor. Du sagst Start oder Nein."),
                          t("All watchers are under Tools › Watchers.", "Alle Beobachter findest du unter Werkzeuge › Beobachter.")],
                  related: ["coordinator", "routine"]),
            Entry(key: "runningTasks", symbol: "waveform.path.ecg", word: t("Running tasks", "Laufende Aufgaben"),
                  text: t("A page that shows which Mochi is working on what right now.",
                          "Eine Seite, die zeigt, welcher Mochi gerade woran arbeitet."),
                  steps: [t("The button with the pulse line in the left bar opens it.", "Der Knopf mit der Pulslinie in der linken Leiste öffnet sie."),
                          t("A click on a task opens its chat.", "Ein Klick auf eine Aufgabe öffnet ihren Chat.")],
                  related: ["routine"]),
            Entry(key: "library", symbol: "books.vertical.fill", word: t("Library", "Bibliothek"),
                  text: t("Every file an agent made, next to its chat. A click opens the file.",
                          "Alle Dateien, die ein Agent gemacht hat, neben seinem Chat. Ein Klick öffnet die Datei."),
                  steps: [t("Open the right column of a chat with the chip button at the top right.", "Öffne die rechte Spalte eines Chats mit dem Chip-Knopf oben rechts."),
                          t("Choose “Library” at its top.", "Wähle oben „Bibliothek“.")],
                  related: ["whiteboard"]),
        ]),
        Group(title: t("Memory", "Gedächtnis"), entries: [
            Entry(key: "memory", symbol: "brain", word: "Mochi Memory",
                  text: t("What your agents remember about you and your work, as notes in folders. You can read and change all of it.",
                          "Was sich deine Agenten über dich und deine Arbeit merken, als Notizen in Ordnern. Du kannst alles lesen und ändern."),
                  steps: [t("Open Tools › Mochi Memory in the left bar.", "Öffne Werkzeuge › Mochi Memory in der linken Leiste."),
                          t("The folders are on the left, the open note in the middle.", "Links siehst du die Ordner, in der Mitte die offene Notiz."),
                          t("Agents write into it themselves. Every note keeps its older versions.", "Agenten schreiben selbst hinein. Jede Notiz behält ihre alten Versionen.")],
                  related: ["link", "net", "dailyNote"]),
            Entry(key: "link", symbol: "link", word: "Link",
                  text: t("A note name in double square brackets, like [[Shop]]. A click on it opens that note.",
                          "Ein Notizname in doppelten eckigen Klammern, wie [[Shop]]. Ein Klick darauf öffnet diese Notiz."),
                  steps: [t("Type [[ and choose a note from the list.", "Tipp [[ und wähl eine Notiz aus der Liste."),
                          t("If you rename a note, every link to it changes too.", "Benennst du eine Notiz um, ändern sich alle Links mit."),
                          t("At the foot of a note you see which notes link to it.", "Unten an einer Notiz siehst du, welche Notizen auf sie verlinken.")],
                  related: ["memory", "net"]),
            Entry(key: "net", symbol: "circle.hexagongrid.fill", word: t("Net", "Netz"),
                  text: t("All notes as dots and all links as lines. Notes that belong together sit close.",
                          "Alle Notizen als Punkte und alle Links als Linien. Was zusammengehört, liegt nah beieinander."),
                  steps: [t("Switch to “Net” at the top of the memory page.", "Schalte oben auf der Gedächtnis-Seite auf „Netz“."),
                          t("Every squad has its own colour.", "Jeder Squad hat seine eigene Farbe.")],
                  related: ["link", "memory"]),
            Entry(key: "dailyNote", symbol: "calendar", word: t("Daily note", "Tagesnotiz"),
                  text: t("One note per day. Agents write into it what they did.",
                          "Eine Notiz pro Tag. Agenten schreiben hinein, was sie getan haben."),
                  steps: [t("“Today” at the top of the memory page opens it.", "„Heute“ oben auf der Gedächtnis-Seite öffnet sie."),
                          t("An overview is on top, the details below.", "Oben steht eine Übersicht, darunter die Details.")],
                  related: ["memory"]),
        ]),
        Group(title: t("On the go", "Unterwegs"), entries: [
            Entry(key: "iphone", symbol: "iphone", word: t("iPhone app", "iPhone-App"),
                  text: t("Write to your coordinator from your iPhone. The answers come back there.",
                          "Schreib deinem Koordinator vom iPhone. Die Antworten kommen dort an."),
                  steps: [t("Go to Settings › Phone & messengers.", "Geh zu Einstellungen › Handy & Messenger."),
                          t("Press Set up next to the Mochi app for iPhone and follow the steps.", "Drück neben der Mochi-App für iPhone auf „Einrichten“ und folge den Schritten.")],
                  related: ["messengers", "approval"]),
            Entry(key: "messengers", symbol: "paperplane.fill", word: "Telegram & WhatsApp",
                  text: t("Your coordinator in the messenger you already use, with voice messages and files.",
                          "Dein Koordinator im Messenger, den du schon nutzt, mit Sprachnachrichten und Dateien."),
                  steps: [t("Go to Settings › Phone & messengers.", "Geh zu Einstellungen › Handy & Messenger."),
                          t("Press Set up next to Telegram or WhatsApp.", "Drück neben Telegram oder WhatsApp auf „Einrichten“."),
                          t("Voice messages are turned into text on your Mac.", "Sprachnachrichten werden auf deinem Mac in Text umgewandelt.")],
                  related: ["iphone"]),
            Entry(key: "services", symbol: "puzzlepiece.extension.fill", word: t("Connected services", "Verbundene Dienste"),
                  text: t("Calendar, e-mail and more that your agents may use, only if you connect them.",
                          "Kalender, E-Mail und mehr, was deine Agenten nutzen dürfen, nur wenn du es verbindest."),
                  steps: [t("Open Tools › Connected services in the left bar.", "Öffne Werkzeuge › Verbundene Dienste in der linken Leiste."),
                          t("Connect only what you want your agents to use.", "Verbinde nur, was deine Agenten nutzen sollen.")],
                  related: ["skills"]),
            Entry(key: "marketplace", symbol: "storefront.fill", word: "Marketplace",
                  text: t("Ready-made squads for one job each. Coming soon.",
                          "Fertige Squads für je eine Aufgabe. Kommt bald."),
                  steps: [t("The shop button in the left bar opens it.", "Der Laden-Knopf in der linken Leiste öffnet ihn."),
                          t("Until then, you put your squad together yourself.", "Bis dahin stellst du deinen Squad selbst zusammen.")],
                  related: ["squad"]),
        ]),
    ] }

    /// Every entry, flat (the tests read these).
    static var entries: [Entry] { groups.flatMap(\.entries) }

    @State private var mode = Mode.simple
    @State private var query = ""
    @State private var chosen = "squad"
    @State private var library = DocsLibrary(parts: [], pages: [:])
    @State private var loaded: Bool? = nil
    /// The open page of the documentation; "" is its overview.
    @State private var page = ""
    @State private var anchor: String? = nil
    @State private var folded = Set<String>()
    @FocusState private var searchFocused: Bool

    private var german: Bool { L10n.language == .de }

    var body: some View {
        VStack(spacing: 0) {
            PageHeader(symbol: "book.closed.fill", title: t("Glossary", "Glossar"),
                       close: close, closeHelp: t("Back to the chat", "Zurück zum Chat")) {
                PillPicker(selection: Binding(get: { mode }, set: { new in query = ""; mode = new }),
                           options: [(Mode.simple, t("Simply explained", "Einfach erklärt")), (Mode.docs, t("Documentation", "Dokumentation"))])
                    .fixedSize()
            } trailing: {
                PageSearchField(prompt: mode == .simple ? t("Search words", "Begriffe suchen") : t("Search the docs", "Doku durchsuchen"),
                                text: $query, width: 240, focus: $searchFocused)
            }
            Rectangle().fill(Desk.rule).frame(height: 1)
            switch mode {
            case .simple: simple
            case .docs: docs
            }
        }
        .task(id: german) {
            library = DocsLibrary.load(from: DocsLibrary.folder, german: german)
            loaded = !library.pages.isEmpty
            if !page.isEmpty, library.pages[page] == nil { page = "" }
            // A short side bar: only the part being read is unfolded.
            foldAll(except: part(of: page) ?? library.parts.first?.title)
        }
        .onAppear { if startInDocs { mode = .docs } }
        .background { Button("") { searchFocused = true }.keyboardShortcut("f").opacity(0).allowsHitTesting(false) }
    }

    // MARK: Simply explained

    private var simpleGroups: [Group] {
        let words = query.lowercased().split(separator: " ").map(String.init)
        return Self.groups.compactMap { group -> Group? in
            let hits = group.entries.filter { entry in
                words.allSatisfy { (entry.word + " " + entry.text + " " + entry.steps.joined(separator: " ")).lowercased().contains($0) }
            }
            return hits.isEmpty ? nil : Group(title: group.title, entries: hits)
        }
    }

    private var simple: some View {
        let groups = simpleGroups
        let shown = groups.flatMap(\.entries)
        let entry = shown.first { $0.key == chosen } ?? shown.first
        return HStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if groups.isEmpty {
                        Text(t("No word matches.", "Kein Begriff passt.")).font(.system(size: 13)).foregroundStyle(Desk.dim).padding(.horizontal, 12)
                    }
                    ForEach(groups) { group in
                        VStack(alignment: .leading, spacing: 1) {
                            sideTitle(group.title)
                            ForEach(group.entries) { item in
                                sideRow(item.word, symbol: item.symbol, chosen: item.key == entry?.key) {
                                    withAnimation(.easeOut(duration: 0.15)) { chosen = item.key }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 12).padding(.vertical, 18)
            }
            .frame(width: 250)
            Rectangle().fill(Desk.rule).frame(width: 1)
            ScrollView {
                if let entry { detail(entry).id(entry.key).transition(.opacity) }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func detail(_ entry: Entry) -> some View {
        VStack(alignment: .leading, spacing: 28) {
            VStack(alignment: .leading, spacing: 16) {
                Image(systemName: entry.symbol).font(.system(size: 22, weight: .semibold)).foregroundStyle(Desk.accent)
                    .frame(width: 56, height: 56).background(Desk.accent.opacity(0.13), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                VStack(alignment: .leading, spacing: 10) {
                    Text(entry.word).font(.system(size: 30, weight: .bold))
                    Text(entry.text).font(.system(size: 16)).foregroundStyle(Desk.dim).lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if !entry.steps.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text(t("How it works", "So geht's")).font(.system(size: 13, weight: .semibold)).foregroundStyle(Desk.dim).padding(.leading, 2)
                    VStack(spacing: 0) {
                        ForEach(Array(entry.steps.enumerated()), id: \.offset) { index, step in
                            HStack(alignment: .firstTextBaseline, spacing: 14) {
                                Text("\(index + 1)").font(.system(size: 12, weight: .bold).monospacedDigit()).foregroundStyle(Desk.accent)
                                    .frame(width: 22, height: 22).background(Desk.accent.opacity(0.13), in: Circle())
                                    .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 4 }
                                Text(step).font(.system(size: 14)).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 0)
                            }
                            .padding(.vertical, 13)
                            if index < entry.steps.count - 1 { Rectangle().fill(Desk.rule).frame(height: 1).padding(.leading, 36) }
                        }
                    }
                    .padding(.horizontal, 16)
                    .background(Desk.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Desk.edge) }
                }
            }
            let related = entry.related.compactMap { key in Self.entries.first { $0.key == key } }
            if !related.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text(t("Goes with", "Passt dazu")).font(.system(size: 13, weight: .semibold)).foregroundStyle(Desk.dim).padding(.leading, 2)
                    FlowRow(spacing: 8) {
                        ForEach(related) { other in
                            Button { query = ""; withAnimation(.easeOut(duration: 0.15)) { chosen = other.key } } label: {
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
        }
        .frame(maxWidth: 560, alignment: .leading)
        .padding(.horizontal, 48).padding(.top, 44).padding(.bottom, 48)
        .frame(maxWidth: .infinity)
    }

    // MARK: Index column (both views)

    private func sideTitle(_ title: String) -> some View {
        Text(title).font(.system(size: 11.5, weight: .semibold)).foregroundStyle(Desk.faint)
            .padding(.horizontal, 12).padding(.bottom, 4)
    }

    private func sideRow(_ title: String, symbol: String? = nil, chosen: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 9) {
                if let symbol {
                    Image(systemName: symbol).font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(chosen ? Desk.accent : Desk.faint).frame(width: 18)
                }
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

    // MARK: Documentation

    @ViewBuilder private var docs: some View {
        if loaded == false {
            VStack(spacing: 8) {
                Text(t("The documentation is missing from this copy.", "Die Dokumentation fehlt in dieser Kopie."))
                    .font(.system(size: 14, weight: .semibold))
                if let url = DocsLibrary.webURL("index", german: german) { Link(t("Read it on mochi-squad.com", "Auf mochi-squad.com lesen"), destination: url) }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            HStack(spacing: 0) {
                docsSidebar.frame(width: 250)
                Rectangle().fill(Desk.rule).frame(width: 1)
                SwiftUI.Group {
                    if !query.trimmingCharacters(in: .whitespaces).isEmpty {
                        results
                    } else if let current = library.pages[page] {
                        DocPageView(page: current, part: part(of: current.name), anchor: $anchor, german: german,
                                    next: neighbour(1), previous: neighbour(-1), open: open)
                            .id(current.name)
                    } else {
                        overview
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private func part(of name: String) -> String? { library.parts.first { $0.pages.contains(name) }?.title }

    private var docsSidebar: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                sideRow(t("Overview", "Übersicht"), symbol: "square.grid.2x2", chosen: page.isEmpty && query.isEmpty) { open("", nil) }
                    .padding(.bottom, 8)
                ForEach(library.parts) { part in
                    let isOpen = !folded.contains(part.title)
                    VStack(alignment: .leading, spacing: 1) {
                        Button { withAnimation(.easeInOut(duration: 0.18)) { if isOpen { folded.insert(part.title) } else { folded.remove(part.title) } } } label: {
                            HStack(spacing: 6) {
                                Text(part.title).font(.system(size: 11.5, weight: .semibold)).foregroundStyle(Desk.faint)
                                Spacer(minLength: 0)
                                Image(systemName: "chevron.right").font(.system(size: 9, weight: .bold)).foregroundStyle(Desk.faint)
                                    .rotationEffect(.degrees(isOpen ? 90 : 0))
                            }
                            .padding(.horizontal, 12).frame(height: 26).contentShape(Rectangle())
                        }
                        .buttonStyle(.press)
                        if isOpen {
                            ForEach(part.pages, id: \.self) { name in
                                sideRow(library.pages[name]?.title ?? name, chosen: name == page && query.isEmpty) { open(name, nil) }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 18)
        }
    }

    /// The start of the documentation: every part with its pages as cards (title and what one learns there).
    private var overview: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 36) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(t("Documentation", "Dokumentation")).font(.system(size: 30, weight: .bold))
                    Text(t("Everything about Mochi Squad in detail. The same as on mochi-squad.com.",
                           "Alles über Mochi Squad im Detail. Genau wie auf mochi-squad.com."))
                        .font(.system(size: 16)).foregroundStyle(Desk.dim)
                }
                ForEach(library.parts) { part in
                    VStack(alignment: .leading, spacing: 12) {
                        Text(part.title).font(.system(size: 19, weight: .bold))
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 250), spacing: 12)], alignment: .leading, spacing: 12) {
                            ForEach(part.pages, id: \.self) { name in
                                if let doc = library.pages[name] { card(doc) }
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: 820, alignment: .leading)
            .padding(.horizontal, 48).padding(.top, 40).padding(.bottom, 56)
            .frame(maxWidth: .infinity)
        }
    }

    private func card(_ doc: DocPage) -> some View {
        Button { open(doc.name, nil) } label: {
            VStack(alignment: .leading, spacing: 6) {
                Text(doc.title).font(.system(size: 14, weight: .semibold)).foregroundStyle(Desk.text)
                Text(doc.summary).font(.system(size: 12.5)).foregroundStyle(Desk.dim).lineSpacing(2).lineLimit(3)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
            .padding(16)
            .background(Desk.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Desk.edge) }
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
    }

    private var results: some View {
        let hits = library.search(query)
        return ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Text(hits.isEmpty ? t("Nothing found. Try another word.", "Nichts gefunden. Versuch ein anderes Wort.")
                                  : t("\(hits.count) results", "\(hits.count) Treffer"))
                    .font(.system(size: 13)).foregroundStyle(Desk.dim).padding(.bottom, 6)
                ForEach(Array(hits.prefix(60).enumerated()), id: \.offset) { _, hit in
                    Button { query = ""; open(hit.page.name, hit.anchor) } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            if let section = part(of: hit.page.name) {
                                Text(section).font(.system(size: 11.5, weight: .medium)).foregroundStyle(Desk.faint)
                            }
                            Text(hit.heading.map { hit.page.title + " › " + $0 } ?? hit.page.title).font(.system(size: 14, weight: .semibold)).foregroundStyle(Desk.text)
                            Text(hit.page.summary).font(.system(size: 12.5)).foregroundStyle(Desk.dim).lineLimit(2)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16).padding(.vertical, 12)
                        .background(Desk.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Desk.edge) }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.press)
                }
            }
            .frame(maxWidth: 680, alignment: .leading)
            .padding(.horizontal, 48).padding(.vertical, 36)
            .frame(maxWidth: .infinity)
        }
    }

    private func neighbour(_ step: Int) -> DocPage? {
        let order = library.order
        guard let index = order.firstIndex(of: page), order.indices.contains(index + step) else { return nil }
        return library.pages[order[index + step]]
    }

    private func open(_ name: String, _ target: String?) {
        guard name.isEmpty || library.pages[name] != nil else { return }
        mode = .docs
        page = name
        anchor = target
        // The part of an opened page unfolds in the side bar; the others fold shut.
        if let section = part(of: name) { withAnimation(.easeInOut(duration: 0.18)) { foldAll(except: section) } }
    }

    private func foldAll(except section: String?) {
        folded = Set(library.parts.map(\.title).filter { $0 != section })
    }
}

/// One page of the documentation: the part it belongs to, title and summary, its blocks in one calm column, and
/// "On this page" beside it on a wide window.
struct DocPageView: View {
    let page: DocPage
    let part: String?
    @Binding var anchor: String?
    let german: Bool
    let next: DocPage?
    let previous: DocPage?
    let open: (String, String?) -> Void

    var body: some View {
        let blocks = page.blocks
        let headings = page.headings.filter { $0.level == 2 }
        GeometryReader { area in
            let wide = area.size.width > 1000 && headings.count > 1
            ScrollViewReader { reader in
                ScrollView {
                    HStack(alignment: .top, spacing: 48) {
                        VStack(alignment: .leading, spacing: 16) {
                            VStack(alignment: .leading, spacing: 10) {
                                if let part { Text(part).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(Desk.accent) }
                                Text(page.title).font(.system(size: 30, weight: .bold))
                                if !page.summary.isEmpty {
                                    inline(page.summary).font(.system(size: 16)).foregroundStyle(Desk.dim).lineSpacing(4)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            .padding(.bottom, 12).id("top")
                            ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in view(block) }
                            footer.padding(.top, 32)
                        }
                        .textSelection(.enabled)
                        .frame(maxWidth: 640, alignment: .leading)
                        if wide {
                            onThisPage(headings, reader: reader).frame(width: 190)
                        }
                    }
                    .padding(.horizontal, 48).padding(.top, 40).padding(.bottom, 56)
                    .frame(maxWidth: .infinity)
                }
                .onAppear { jump(reader) }
                .onChange(of: anchor) { _, _ in jump(reader) }
            }
        }
        .environment(\.openURL, OpenURLAction { url in
            if url.scheme == "mochi-doc" {
                let parts = url.absoluteString.dropFirst("mochi-doc:".count).split(separator: "#", maxSplits: 1, omittingEmptySubsequences: false).map(String.init)
                let name = parts.first ?? ""
                open(name.isEmpty ? page.name : name, parts.count > 1 ? parts[1] : nil)
                return .handled
            }
            if url.absoluteString.hasPrefix("#") {
                anchor = String(url.absoluteString.dropFirst())
                return .handled
            }
            return .systemAction
        })
    }

    private func onThisPage(_ headings: [(text: String, anchor: String, level: Int)], reader: ScrollViewProxy) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(t("On this page", "Auf dieser Seite")).font(.system(size: 11.5, weight: .semibold)).foregroundStyle(Desk.faint)
                .padding(.bottom, 2)
            ForEach(headings, id: \.anchor) { heading in
                Button { anchor = heading.anchor; jump(reader) } label: {
                    Text(heading.text.replacingOccurrences(of: "`", with: ""))
                        .font(.system(size: 12.5)).foregroundStyle(anchor == heading.anchor ? Desk.text : Desk.dim)
                        .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.press)
            }
        }
        .padding(.top, 8)
    }

    private func jump(_ reader: ScrollViewProxy) {
        guard let anchor else { return }
        DispatchQueue.main.async { withAnimation(.easeInOut(duration: 0.25)) { reader.scrollTo(anchor, anchor: .top) } }
    }

    private func inline(_ text: String) -> Text {
        let markdown = DocPage.inlineMarkdown(text)
        if var rich = try? AttributedString(markdown: markdown, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)) {
            for run in rich.runs where run.link != nil { rich[run.range].foregroundColor = Desk.accent }
            for run in rich.runs where run.inlinePresentationIntent?.contains(.code) == true {
                rich[run.range].font = .system(size: 13, design: .monospaced)
                rich[run.range].foregroundColor = Desk.text
            }
            return Text(rich)
        }
        return Text(text)
    }

    private let bodyFont = Font.system(size: 14.5)

    @ViewBuilder private func view(_ block: DocPage.Block) -> some View {
        switch block {
        case let .heading(level, text, id):
            inline(text).font(.system(size: level == 2 ? 21 : level == 3 ? 16.5 : 14.5, weight: level == 2 ? .bold : .semibold))
                .padding(.top, level == 2 ? 26 : 12)
                .id(id)
        case let .paragraph(text):
            inline(text).font(bodyFont).foregroundStyle(Desk.text.opacity(0.86)).lineSpacing(5)
                .fixedSize(horizontal: false, vertical: true)
        case let .list(items):
            VStack(alignment: .leading, spacing: 9) {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        if let number = item.number {
                            Text(number.replacingOccurrences(of: ".", with: "")).font(.system(size: 11.5, weight: .bold).monospacedDigit())
                                .foregroundStyle(Desk.accent)
                                .frame(width: 20, height: 20).background(Desk.accent.opacity(0.13), in: Circle())
                                .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 4 }
                        } else {
                            Circle().fill(Desk.dim).frame(width: 4.5, height: 4.5)
                                .alignmentGuide(.firstTextBaseline) { $0[.bottom] + 4 }
                                .frame(width: 20)
                        }
                        inline(item.text).font(bodyFont).foregroundStyle(Desk.text.opacity(0.86)).lineSpacing(4)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.leading, CGFloat(item.level) * 28)
                }
            }
            .padding(.vertical, 2)
        case let .table(header, rows):
            if header.count == 2 { definitions(rows) } else { table(header, rows) }
        case let .code(text):
            ScrollView(.horizontal, showsIndicators: false) {
                Text(text).font(.system(size: 12.5, design: .monospaced)).foregroundStyle(Desk.text.opacity(0.9)).padding(16)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Desk.edge) }
        case let .note(kind, text):
            let tint = kind == "WARNING" ? Desk.warning : kind == "TIP" ? Desk.success : Desk.accent
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: kind == "WARNING" ? "exclamationmark.triangle.fill" : kind == "TIP" ? "lightbulb.fill" : "info.circle.fill")
                    .font(.system(size: 14, weight: .semibold)).foregroundStyle(tint).padding(.top, 1)
                inline(text).font(.system(size: 14)).foregroundStyle(Desk.text.opacity(0.88)).lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(16)
            .background(tint.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(tint.opacity(0.22)) }
        }
    }

    /// A two-column table ("Setting | What it does"): each row as a name with its explanation under it, which reads
    /// far calmer in a narrow column than two cramped cells.
    private func definitions(_ rows: [[String]]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                VStack(alignment: .leading, spacing: 4) {
                    inline(row.first ?? "").font(.system(size: 14, weight: .semibold))
                    if row.count > 1 {
                        inline(row[1]).font(.system(size: 13.5)).foregroundStyle(Desk.dim).lineSpacing(3.5)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 13)
                if index < rows.count - 1 { Rectangle().fill(Desk.rule).frame(height: 1) }
            }
        }
        .padding(.horizontal, 18)
        .background(Desk.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Desk.edge) }
    }

    private func table(_ header: [String], _ rows: [[String]]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            tableRow(header, bold: true)
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                Rectangle().fill(Desk.rule).frame(height: 1)
                tableRow(row, bold: false)
            }
        }
        .padding(.horizontal, 16)
        .background(Desk.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Desk.edge) }
    }

    private func tableRow(_ cells: [String], bold: Bool) -> some View {
        HStack(alignment: .top, spacing: 16) {
            ForEach(Array(cells.enumerated()), id: \.offset) { _, cell in
                inline(cell).font(.system(size: bold ? 12 : 13, weight: bold ? .semibold : .regular))
                    .foregroundStyle(bold ? Desk.dim : Desk.text.opacity(0.85)).lineSpacing(2.5)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.vertical, 11)
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                if let previous { pager(previous, label: t("Previous", "Zurück"), leading: true) } else { Color.clear.frame(maxWidth: .infinity, maxHeight: 1) }
                if let next { pager(next, label: t("Next", "Weiter"), leading: false) } else { Color.clear.frame(maxWidth: .infinity, maxHeight: 1) }
            }
            HStack(spacing: 6) {
                if !page.version.isEmpty { Text(t("Docs for version \(page.version)", "Doku für Version \(page.version)")) }
                if let url = DocsLibrary.webURL(page.name, german: german) {
                    Text("·")
                    Link(t("Open on mochi-squad.com", "Auf mochi-squad.com öffnen"), destination: url)
                }
            }
            .font(.system(size: 12)).foregroundStyle(Desk.faint)
        }
    }

    private func pager(_ target: DocPage, label: String, leading: Bool) -> some View {
        Button { open(target.name, nil) } label: {
            VStack(alignment: leading ? .leading : .trailing, spacing: 4) {
                Text(label).font(.system(size: 11.5)).foregroundStyle(Desk.faint)
                HStack(spacing: 5) {
                    if leading { Image(systemName: "chevron.left").font(.system(size: 10, weight: .semibold)) }
                    Text(target.title).font(.system(size: 14, weight: .semibold)).lineLimit(1)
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
