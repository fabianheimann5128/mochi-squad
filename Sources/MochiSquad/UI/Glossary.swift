import AppKit
import SwiftUI

/// The glossary: a page of its own with two views. "Simply explained" says every word of Mochi Squad in one or two
/// plain sentences; "Documentation" is the full documentation of mochi-squad.com, bundled (DocsLibrary), so it reads
/// exactly like the website.
struct Glossary: View {
    var close: () -> Void = {}
    /// Opens straight at the documentation (the coordinator may ask for it).
    var startInDocs = false

    enum Mode: Hashable { case simple, docs }

    struct Entry: Identifiable {
        let symbol: String
        let word: String
        let text: String
        /// The page of the documentation that says more (shown only if the bundled docs have it).
        var doc: String? = nil
        var anchor: String? = nil
        var id: String { word }
    }

    struct Group: Identifiable {
        let title: String
        let entries: [Entry]
        var id: String { title }
    }

    static var groups: [Group] { [
        Group(title: t("The basics", "Die Grundlagen"), entries: [
            Entry(symbol: "person.3.fill", word: "Squad",
                  text: t("Your team for one project. Every squad has its own folder where its work is saved.",
                          "Dein Team für ein Projekt. Jeder Squad hat einen eigenen Ordner, in dem seine Arbeit liegt."), doc: "first-project"),
            Entry(symbol: "star.fill", word: t("Coordinator", "Koordinator"),
                  text: t("The one you talk to. Tell it what you need. It hires agents and hands out the work.",
                          "Dein Ansprechpartner. Sag ihm, was du brauchst. Er stellt Agenten an und verteilt die Arbeit."), doc: "coordinator"),
            Entry(symbol: "person.fill", word: "Agent",
                  text: t("A team member with one job, such as research or code. It runs on Claude Code or Codex.",
                          "Ein Teammitglied mit einer Aufgabe, zum Beispiel Recherche oder Code. Es läuft mit Claude Code oder Codex."), doc: "agents"),
            Entry(symbol: "creditcard.fill", word: t("Plan", "Abo"),
                  text: t("Your agents work with your own Claude or ChatGPT plan. Mochi Squad stores no passwords.",
                          "Deine Agenten arbeiten mit deinem eigenen Claude- oder ChatGPT-Abo. Mochi Squad speichert keine Passwörter."), doc: "subscriptions"),
            Entry(symbol: "gauge.with.dots.needle.50percent", word: t("Plan limit", "Abo-Limit"),
                  text: t("Every plan allows only so much work at a time. The round gauge in the left bar shows how much is left.",
                          "Jedes Abo erlaubt nur eine bestimmte Menge Arbeit. Die runde Anzeige in der linken Leiste zeigt, wie viel übrig ist."), doc: "plan-usage"),
        ]),
        Group(title: t("Safety", "Sicherheit"), entries: [
            Entry(symbol: "hand.raised.fill", word: t("Approval", "Freigabe"),
                  text: t("Before an agent does something important, it asks you. You see in plain words what will happen and say yes or no.",
                          "Bevor ein Agent etwas Wichtiges tut, fragt er dich. Du siehst in klaren Worten, was passiert, und sagst Ja oder Nein."), doc: "chat"),
            Entry(symbol: "lock.fill", word: t("Rights", "Rechte"),
                  text: t("How much an agent may do. “Look only” changes nothing. “Work in its folder” is right for most agents. “Full access” may do anything on this Mac.",
                          "Wie viel ein Agent darf. „Nur anschauen“ ändert nichts. „Im Squad-Ordner arbeiten“ passt für die meisten Agenten. „Vollzugriff“ darf alles auf diesem Mac."), doc: "access-levels"),
        ]),
        Group(title: t("Working together", "Zusammenarbeiten"), entries: [
            Entry(symbol: "clock.arrow.circlepath", word: t("Routine", "Routine"),
                  text: t("A task an agent does by itself at set times, for example every Monday morning.",
                          "Eine Aufgabe, die ein Agent zu festen Zeiten von selbst erledigt, zum Beispiel jeden Montagmorgen."), doc: "routines"),
            Entry(symbol: "graduationcap.fill", word: "Skills",
                  text: t("Extra abilities your agents can use, for example editing videos or reading PDFs.",
                          "Zusätzliche Fähigkeiten, die deine Agenten nutzen können, zum Beispiel Videos schneiden oder PDFs lesen."), doc: "skills"),
            Entry(symbol: "hand.point.up.left.fill", word: t("Show me", "Zeig's mir"),
                  text: t("You do a task once on your Mac while your Mochi watches. Afterwards it can do the task alone.",
                          "Du machst eine Aufgabe einmal am Mac vor, dein Mochi schaut zu. Danach kann er sie allein."), doc: "show-me"),
            Entry(symbol: "rectangle.split.2x1.fill", word: "Whiteboard",
                  text: t("A board beside the chat. The agent draws on it while you talk, for example a mind map or a plan.",
                          "Eine Tafel neben dem Chat. Der Agent zeichnet darauf, während ihr redet, zum Beispiel eine Mindmap oder einen Plan."), doc: "whiteboard"),
            Entry(symbol: "eye.fill", word: t("Watcher", "Beobachter"),
                  text: t("Mochi checks something for you at regular times and tells you only when it happens.",
                          "Mochi prüft regelmäßig etwas für dich und meldet sich nur, wenn es passiert."), doc: "watchers"),
            Entry(symbol: "waveform.path.ecg", word: t("Running tasks", "Laufende Aufgaben"),
                  text: t("A page that shows which Mochi is working on what right now.",
                          "Eine Seite, die zeigt, welcher Mochi gerade woran arbeitet.")),
            Entry(symbol: "books.vertical.fill", word: t("Library", "Bibliothek"),
                  text: t("Every file an agent made, next to its chat. A click opens the file.",
                          "Alle Dateien, die ein Agent gemacht hat, neben seinem Chat. Ein Klick öffnet die Datei.")),
        ]),
        Group(title: t("Memory", "Gedächtnis"), entries: [
            Entry(symbol: "brain", word: "Mochi Memory",
                  text: t("What your agents remember about you and your work, as notes in folders. You can read and change all of it.",
                          "Was sich deine Agenten über dich und deine Arbeit merken, als Notizen in Ordnern. Du kannst alles lesen und ändern."), doc: "memory"),
            Entry(symbol: "link", word: "Link",
                  text: t("A note name in double square brackets, like [[Shop]]. A click on it opens that note.",
                          "Ein Notizname in doppelten eckigen Klammern, wie [[Shop]]. Ein Klick darauf öffnet diese Notiz."), doc: "memory"),
            Entry(symbol: "circle.hexagongrid.fill", word: t("Net", "Netz"),
                  text: t("All notes as dots and all links as lines. Notes that belong together sit close.",
                          "Alle Notizen als Punkte und alle Links als Linien. Was zusammengehört, liegt nah beieinander."), doc: "memory"),
            Entry(symbol: "calendar", word: t("Daily note", "Tagesnotiz"),
                  text: t("One note per day. Agents write into it what they did. “Today” opens it.",
                          "Eine Notiz pro Tag. Agenten schreiben hinein, was sie getan haben. „Heute“ öffnet sie."), doc: "memory"),
        ]),
        Group(title: t("On the go", "Unterwegs"), entries: [
            Entry(symbol: "iphone", word: t("iPhone app", "iPhone-App"),
                  text: t("Write to your coordinator from your iPhone. The answers come back there.",
                          "Schreib deinem Koordinator vom iPhone. Die Antworten kommen dort an."), doc: "iphone-app"),
            Entry(symbol: "paperplane.fill", word: "Telegram & WhatsApp",
                  text: t("Your coordinator in the messenger you already use, with voice messages and files.",
                          "Dein Koordinator im Messenger, den du schon nutzt, mit Sprachnachrichten und Dateien."), doc: "messengers"),
            Entry(symbol: "puzzlepiece.extension.fill", word: t("Connected services", "Verbundene Dienste"),
                  text: t("Calendar, e-mail and more that your agents may use, only if you connect them.",
                          "Kalender, E-Mail und mehr, was deine Agenten nutzen dürfen, nur wenn du es verbindest."), doc: "connectors"),
            Entry(symbol: "storefront.fill", word: "Marketplace",
                  text: t("Ready-made squads for one job each. Coming soon.",
                          "Fertige Squads für je eine Aufgabe. Kommt bald.")),
        ]),
    ] }

    /// Every entry, flat (the coordinator's guide and the tests read these).
    static var entries: [Entry] { groups.flatMap(\.entries) }

    @State private var mode = Mode.simple
    @State private var query = ""
    @State private var library = DocsLibrary(parts: [], pages: [:])
    @State private var loaded: Bool? = nil
    @State private var page = ""
    @State private var anchor: String? = nil
    @State private var back = [String]()
    @FocusState private var searchFocused: Bool

    private var german: Bool { L10n.language == .de }

    var body: some View {
        VStack(spacing: 0) {
            PageHeader(symbol: "book.closed.fill", title: t("Glossary", "Glossar"),
                       back: mode == .docs && !back.isEmpty ? { goBack() } : nil, backHelp: t("Back", "Zurück"),
                       close: close, closeHelp: t("Back to the chat", "Zurück zum Chat")) {
                PillPicker(selection: Binding(get: { mode }, set: { chosen in query = ""; back = []; mode = chosen }),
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
            if library.pages[page] == nil { page = library.order.first ?? "" }
        }
        .onAppear { if startInDocs { mode = .docs } }
        .background { Button("") { searchFocused = true }.keyboardShortcut("f").opacity(0).allowsHitTesting(false) }
    }

    // MARK: Simply explained

    private var simple: some View {
        let words = query.lowercased().split(separator: " ").map(String.init)
        let groups = Self.groups.compactMap { group -> Group? in
            let hits = group.entries.filter { entry in words.allSatisfy { (entry.word + " " + entry.text).lowercased().contains($0) } }
            return hits.isEmpty ? nil : Group(title: group.title, entries: hits)
        }
        return ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(t("Simply explained", "Einfach erklärt")).font(.system(size: 24, weight: .bold))
                    Text(t("Every word of Mochi Squad in one or two plain sentences.",
                           "Jeder Begriff von Mochi Squad in ein, zwei einfachen Sätzen."))
                        .font(.system(size: 13.5)).foregroundStyle(Desk.dim)
                }
                if groups.isEmpty {
                    Text(t("No word matches. Try the documentation.", "Kein Begriff passt. Versuch es in der Dokumentation."))
                        .font(.system(size: 13.5)).foregroundStyle(Desk.dim)
                }
                ForEach(groups) { group in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(group.title).font(.system(size: 13, weight: .semibold)).foregroundStyle(Desk.dim).padding(.leading, 2)
                        VStack(spacing: 0) {
                            ForEach(Array(group.entries.enumerated()), id: \.element.id) { index, entry in
                                term(entry)
                                if index < group.entries.count - 1 { Rectangle().fill(Desk.rule).frame(height: 1).padding(.leading, 50) }
                            }
                        }
                        .padding(.horizontal, 16)
                        .background(Desk.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Desk.edge) }
                    }
                }
            }
            .frame(maxWidth: 680, alignment: .leading)
            .padding(.horizontal, 40).padding(.top, 30).padding(.bottom, 48)
            .frame(maxWidth: .infinity)
        }
    }

    private func term(_ entry: Entry) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: entry.symbol).font(.system(size: 13, weight: .semibold)).foregroundStyle(Desk.accent)
                .frame(width: 30, height: 30).background(Desk.accent.opacity(0.13), in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(entry.word).font(.system(size: 13.5, weight: .semibold))
                Text(entry.text).font(.system(size: 13)).foregroundStyle(Desk.dim).lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 12)
            if let doc = entry.doc, library.pages[doc] != nil {
                Button { open(doc, anchor: entry.anchor) } label: {
                    HStack(spacing: 4) {
                        Text(t("Read more", "Mehr lesen"))
                        Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold))
                    }
                    .font(.system(size: 12.5, weight: .medium)).foregroundStyle(Desk.accent)
                }
                .buttonStyle(.press)
                .help(t("Open “\(library.pages[doc]?.title ?? "")” in the documentation", "„\(library.pages[doc]?.title ?? "")“ in der Dokumentation öffnen"))
            }
        }
        .padding(.vertical, 12)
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
                if query.trimmingCharacters(in: .whitespaces).isEmpty, let current = library.pages[page] {
                    DocPageView(page: current, anchor: $anchor, german: german, next: neighbour(1), previous: neighbour(-1), open: open)
                        .id(current.name)
                } else {
                    results
                }
            }
        }
    }

    private var docsSidebar: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ForEach(library.parts) { part in
                    VStack(alignment: .leading, spacing: 1) {
                        Text(part.title.uppercased()).font(.system(size: 11, weight: .semibold)).tracking(0.4).foregroundStyle(Desk.faint)
                            .padding(.horizontal, 12).padding(.bottom, 5)
                        ForEach(part.pages, id: \.self) { name in
                            let chosen = name == page && query.isEmpty
                            Button { open(name, anchor: nil) } label: {
                                Text(library.pages[name]?.title ?? name)
                                    .font(.system(size: 13, weight: chosen ? .semibold : .regular))
                                    .foregroundStyle(chosen ? Desk.text : Desk.dim)
                                    .lineLimit(1)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.horizontal, 12).frame(height: 28)
                                    .background(chosen ? Desk.selected : .clear, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.press)
                        }
                    }
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 18)
        }
    }

    private var results: some View {
        let hits = library.search(query)
        return ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                Text(hits.isEmpty ? t("Nothing found. Try another word.", "Nichts gefunden. Versuch ein anderes Wort.")
                                  : t("\(hits.count) results", "\(hits.count) Treffer"))
                    .font(.system(size: 13)).foregroundStyle(Desk.dim).padding(.bottom, 8)
                ForEach(Array(hits.prefix(60).enumerated()), id: \.offset) { _, hit in
                    Button { query = ""; open(hit.page.name, anchor: hit.anchor) } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(hit.heading.map { hit.page.title + " › " + $0 } ?? hit.page.title).font(.system(size: 14, weight: .semibold)).foregroundStyle(Desk.text)
                            Text(hit.page.summary).font(.system(size: 12.5)).foregroundStyle(Desk.dim).lineLimit(2)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 14).padding(.vertical, 10)
                        .background(Desk.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.press)
                }
            }
            .frame(maxWidth: 680, alignment: .leading)
            .padding(.horizontal, 40).padding(.vertical, 30)
            .frame(maxWidth: .infinity)
        }
    }

    private func neighbour(_ step: Int) -> DocPage? {
        let order = library.order
        guard let index = order.firstIndex(of: page), order.indices.contains(index + step) else { return nil }
        return library.pages[order[index + step]]
    }

    private func open(_ name: String, anchor target: String?) {
        guard library.pages[name] != nil else { return }
        // "" stands for "Simply explained": back from the docs leads there again.
        if mode == .simple { back.append("") } else if name != page { back.append(page) }
        mode = .docs
        page = name
        anchor = target
    }

    private func goBack() {
        guard let last = back.popLast() else { return }
        if last.isEmpty { mode = .simple; return }
        page = last
        anchor = nil
    }
}

/// One page of the documentation, laid out like the website: title, summary, then its blocks.
struct DocPageView: View {
    let page: DocPage
    @Binding var anchor: String?
    let german: Bool
    let next: DocPage?
    let previous: DocPage?
    let open: (String, String?) -> Void

    var body: some View {
        ScrollViewReader { reader in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(page.title).font(.system(size: 28, weight: .bold))
                        if !page.summary.isEmpty {
                            inline(page.summary).font(.system(size: 15)).foregroundStyle(Desk.dim).lineSpacing(3)
                        }
                    }
                    .padding(.bottom, 8).id("top")
                    ForEach(Array(page.blocks.enumerated()), id: \.offset) { _, block in
                        view(block)
                    }
                    footer.padding(.top, 24)
                }
                .textSelection(.enabled)
                .frame(maxWidth: 700, alignment: .leading)
                .padding(.horizontal, 44).padding(.top, 32).padding(.bottom, 48)
                .frame(maxWidth: .infinity)
            }
            .onAppear { jump(reader) }
            .onChange(of: anchor) { _, _ in jump(reader) }
        }
        .environment(\.openURL, OpenURLAction { url in
            if url.scheme == "mochi-doc" {
                let parts = url.absoluteString.dropFirst("mochi-doc:".count).split(separator: "#", maxSplits: 1).map(String.init)
                if let name = parts.first { open(name.isEmpty ? page.name : name, parts.count > 1 ? parts[1] : nil) }
                return .handled
            }
            if url.scheme == nil || url.absoluteString.hasPrefix("#"), let fragment = url.fragment ?? Optional(url.absoluteString.dropFirst().description) {
                anchor = fragment
                return .handled
            }
            return .systemAction
        })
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
                rich[run.range].font = .system(size: 12.5, design: .monospaced)
                rich[run.range].backgroundColor = Desk.card
            }
            return Text(rich)
        }
        return Text(text)
    }

    @ViewBuilder private func view(_ block: DocPage.Block) -> some View {
        switch block {
        case let .heading(level, text, id):
            inline(text).font(.system(size: level == 2 ? 20 : level == 3 ? 16 : 14, weight: level == 2 ? .bold : .semibold))
                .padding(.top, level == 2 ? 18 : 8)
                .id(id)
        case let .paragraph(text):
            inline(text).font(.system(size: 14)).foregroundStyle(Desk.text.opacity(0.88)).lineSpacing(3.5)
                .fixedSize(horizontal: false, vertical: true)
        case let .list(items):
            VStack(alignment: .leading, spacing: 7) {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    HStack(alignment: .firstTextBaseline, spacing: 9) {
                        if let number = item.number {
                            Text(number).font(.system(size: 13.5, weight: .semibold).monospacedDigit()).foregroundStyle(Desk.dim)
                                .frame(minWidth: 18, alignment: .trailing)
                        } else {
                            Circle().fill(Desk.faint).frame(width: 5, height: 5).alignmentGuide(.firstTextBaseline) { $0[.bottom] + 4 }
                                .frame(width: 18)
                        }
                        inline(item.text).font(.system(size: 14)).foregroundStyle(Desk.text.opacity(0.88)).lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.leading, CGFloat(item.level) * 24)
                }
            }
        case let .table(header, rows):
            VStack(alignment: .leading, spacing: 0) {
                tableRow(header, bold: true)
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    Rectangle().fill(Desk.rule).frame(height: 1)
                    tableRow(row, bold: false)
                }
            }
            .padding(.horizontal, 14)
            .background(Desk.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Desk.edge) }
        case let .code(text):
            ScrollView(.horizontal, showsIndicators: false) {
                Text(text).font(.system(size: 12.5, design: .monospaced)).foregroundStyle(Desk.text.opacity(0.9))
                    .padding(14)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Desk.edge) }
        case let .note(kind, text):
            let tint = kind == "WARNING" ? Desk.warning : kind == "TIP" ? Desk.success : Desk.accent
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: kind == "WARNING" ? "exclamationmark.triangle.fill" : kind == "TIP" ? "lightbulb.fill" : "info.circle.fill")
                    .font(.system(size: 13, weight: .semibold)).foregroundStyle(tint).padding(.top, 2)
                VStack(alignment: .leading, spacing: 3) {
                    Text(noteTitle(kind)).font(.system(size: 13, weight: .semibold)).foregroundStyle(tint)
                    inline(text).font(.system(size: 13.5)).foregroundStyle(Desk.text.opacity(0.88)).lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .background(tint.opacity(0.09), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(tint.opacity(0.25)) }
        }
    }

    private func noteTitle(_ kind: String) -> String {
        switch kind {
        case "WARNING": t("Careful", "Achtung")
        case "TIP": t("Tip", "Tipp")
        default: t("Note", "Hinweis")
        }
    }

    private func tableRow(_ cells: [String], bold: Bool) -> some View {
        HStack(alignment: .top, spacing: 16) {
            ForEach(Array(cells.enumerated()), id: \.offset) { index, cell in
                inline(cell).font(.system(size: 13, weight: bold ? .semibold : .regular))
                    .foregroundStyle(bold ? Desk.text : Desk.text.opacity(0.85)).lineSpacing(2.5)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: index == 0 && cells.count > 1 ? 190 : .infinity, alignment: .leading)
            }
        }
        .padding(.vertical, 10)
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 16) {
            Rectangle().fill(Desk.rule).frame(height: 1)
            HStack(spacing: 12) {
                if let previous {
                    pager(previous, label: t("Previous", "Zurück"), leading: true)
                }
                Spacer(minLength: 0)
                if let next {
                    pager(next, label: t("Next", "Weiter"), leading: false)
                }
            }
            HStack(spacing: 6) {
                if !page.version.isEmpty {
                    Text(t("Docs for version \(page.version)", "Doku für Version \(page.version)"))
                }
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
            VStack(alignment: leading ? .leading : .trailing, spacing: 3) {
                Text(label).font(.system(size: 11.5)).foregroundStyle(Desk.faint)
                HStack(spacing: 5) {
                    if leading { Image(systemName: "chevron.left").font(.system(size: 10, weight: .semibold)) }
                    Text(target.title).font(.system(size: 13.5, weight: .semibold))
                    if !leading { Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold)) }
                }
                .foregroundStyle(Desk.text)
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            .background(Desk.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Desk.edge) }
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
    }
}
