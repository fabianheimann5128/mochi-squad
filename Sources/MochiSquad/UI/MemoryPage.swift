import AppKit
import SwiftUI

/// Mochi Memory as a page of its own (like the marketplace): the vault's folders on the left, the open note in the
/// middle, or the whole vault as a net. Plain Markdown with [[links]] and properties, the same folder Obsidian opens.
struct MemoryPage: View {
    let close: () -> Void
    @EnvironmentObject private var memory: MemoryStore
    @StateObject private var vault: Vault
    @State private var mode = Mode.files
    @State private var current: String?
    @State private var history = [String]()
    @State private var ahead = [String]()
    @State private var query = ""
    /// The full-text hits and the search they belong to (worked out off the main thread, a moment after typing).
    @State private var found: (query: String, hits: [(path: String, line: String?)])?
    @State private var expanded = Set<String>()
    @State private var renaming: String?
    @State private var newName = ""
    @State private var problem: String?
    @State private var showSettings = false
    @State private var dropTarget: String?
    @ObservedObject private var keeper = MemoryKeeper.shared
    @FocusState private var searchFocused: Bool
    /// The quick switcher (⌘O): a name, the arrow keys, ↩.
    @State private var switching = false
    @State private var switchQuery = ""
    @State private var switchIndex = 0
    @FocusState private var switchFocused: Bool

    enum Mode: String, CaseIterable { case files, graph }

    init(folder: URL, close: @escaping () -> Void) {
        self.close = close
        _vault = StateObject(wrappedValue: Vault(root: folder, keeper: MemoryKeeper.shared))
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Rectangle().fill(Desk.rule).frame(height: 1)
            // Something that looked like a password or key was taken out of a note lately: said once, quietly.
            if let notice = keeper.removed.first, notice.date > Date().addingTimeInterval(-3600) {
                HStack(spacing: 8) {
                    Image(systemName: "lock.shield").foregroundStyle(Desk.success)
                    Text(notice.new
                         ? t("Mochi took something that looked like a password or key out of the new note “\(notice.note)”. The rest of the line stayed.",
                             "Mochi hat aus der neuen Notiz „\(notice.note)“ etwas entfernt, das wie ein Passwort oder Schlüssel aussah. Der Rest der Zeile ist geblieben.")
                         : t("Mochi took something that looked like a password or key out of “\(notice.note)”. The rest of the line stayed. The version before is under Earlier versions.",
                             "Mochi hat aus „\(notice.note)“ etwas entfernt, das wie ein Passwort oder Schlüssel aussah. Der Rest der Zeile ist geblieben. Die Version davor liegt unter Frühere Versionen."))
                        .foregroundStyle(Desk.dim).lineLimit(2)
                    Spacer(minLength: 0)
                }
                .font(.system(size: 12)).padding(.horizontal, 18).padding(.vertical, 8)
                Rectangle().fill(Desk.rule).frame(height: 1)
            }
            switch mode {
            case .files:
                HStack(spacing: 0) {
                    sidebar.frame(width: 270)
                    Rectangle().fill(Desk.rule).frame(width: 1)
                    if let current, vault.scan.notes[current] != nil || ((try? vault.url(for: current)).map { FileManager.default.fileExists(atPath: $0.path) } ?? false) {
                        NoteEditor(vault: vault, path: current, open: open,
                                   back: history.isEmpty ? nil : goBack, forward: ahead.isEmpty ? nil : goForward,
                                   searchTag: { tag in query = "#" + tag })
                            .id(current)
                    } else {
                        empty
                    }
                }
            case .graph:
                VaultGraphView(vault: vault, current: current) { path in open(path); withAnimation(.easeInOut(duration: 0.2)) { mode = .files } }
            }
        }
        .background(Desk.canvas)
        .overlay(alignment: .top) { if switching { switcher.padding(.top, 70).transition(.opacity.combined(with: .move(edge: .top))) } }
        // The keys of a notes app: ⌘O opens any note by name, ⌘F searches, ⇧⌘N starts a note (⌘N is a new agent).
        .background {
            Group {
                Button("") { withAnimation(.easeOut(duration: 0.12)) { switchQuery = ""; switchIndex = 0; switching = true } }.keyboardShortcut("o")
                Button("") { if mode == .graph { mode = .files }; searchFocused = true }.keyboardShortcut("f")
                Button("") { newNote(in: currentFolder) }.keyboardShortcut("n", modifiers: [.command, .shift])
            }.opacity(0).allowsHitTesting(false).accessibilityHidden(true)
        }
        // The vault is kept fresh by this task: it ends when the page closes, also when that happens during the first scan.
        .task {
            await vault.refresh()
            guard !Task.isCancelled else { return }
            if current == nil { current = start }
            if let current { reveal(current) }
            await vault.keepFresh()
        }
        // The search runs a moment after the last letter typed, off the main thread; a newer one cancels it.
        .task(id: SearchKey(query: query, generation: vault.generation)) { await search() }
        .onChange(of: memory.folder) { _, folder in vault.use(root: folder); current = nil; history = []; ahead = [] }
        .sheet(isPresented: $showSettings) { MemoryView().dialogStyle() }
    }

    /// The note to begin with: the one about the user, else the first at the top.
    private var start: String? {
        let notes = vault.scan.notes.keys.sorted()
        return notes.first { $0.lowercased().hasSuffix("about me.md") || $0.lowercased().hasSuffix("über mich.md") } ?? notes.first
    }

    // MARK: Header

    private var header: some View {
        PageHeader(symbol: "brain", title: t("Memory", "Gedächtnis"), close: close, closeHelp: t("Close the memory", "Gedächtnis schließen")) {
            PillPicker(selection: $mode, options: [(Mode.files, t("Files", "Dateien")), (Mode.graph, t("Net", "Netz"))])
                .fixedSize().padding(.leading, 6)
        } trailing: {
            Button(action: openToday) {
                Label(t("Today", "Heute"), systemImage: "calendar").font(.system(size: 13, weight: .medium))
                    .padding(.horizontal, 12).frame(height: 32).background(Desk.card, in: Capsule()).overlay { Capsule().strokeBorder(Desk.edge) }
            }.buttonStyle(.press).help(t("Today's daily note: what you, your Mochi and its helpers did today", "Die Tagesnotiz von heute: was du, dein Mochi und seine Helfer heute gemacht habt"))
            PageSearchField(prompt: t("Search notes", "Notizen durchsuchen"), text: $query, width: 230, focus: $searchFocused)
                .onSubmit { if mode == .graph { mode = .files } }
            Menu {
                Button(t("Show in Finder", "Im Finder zeigen")) { NSWorkspace.shared.activateFileViewerSelecting([current.flatMap { try? vault.url(for: $0) } ?? vault.root]) }
                if Obsidian.installed {
                    Button(t("Open in Obsidian", "In Obsidian öffnen")) {
                        let target = current.flatMap { try? vault.url(for: $0) } ?? vault.root
                        Obsidian.show(target, fallback: vault.root, known: [])
                    }
                }
                Divider()
                Button(t("Folder & Obsidian …", "Ordner & Obsidian …")) { showSettings = true }
            } label: {
                Image(systemName: "ellipsis").font(.system(size: 13, weight: .semibold)).frame(width: 30, height: 30)
                    .background(Desk.hover, in: Circle()).overlay { Circle().strokeBorder(Desk.edge) }
            }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().help(t("More", "Mehr"))
        }
    }

    // MARK: Quick switcher

    /// Notes matching the typed name, best first: names that begin with it, then names that contain it, then paths;
    /// without a name, the notes changed last.
    private var switchHits: [String] {
        let words = switchQuery.lowercased().split(separator: " ").map(String.init)
        let all = vault.scan.notes.keys
        guard !words.isEmpty else {
            let changed = Dictionary(uniqueKeysWithValues: Self.flatten(vault.scan.tree).map { ($0.path, $0.modified) })
            return Array(all.sorted { (changed[$0] ?? .distantPast) > (changed[$1] ?? .distantPast) }.prefix(12))
        }
        func rank(_ path: String) -> Int? {
            let name = GraphSimulation.name(of: path).lowercased(), lower = path.lowercased()
            guard words.allSatisfy(lower.contains) else { return nil }
            if name.hasPrefix(words[0]) { return 0 }
            return words.allSatisfy(name.contains) ? 1 : 2
        }
        return Array(all.compactMap { path in rank(path).map { (path, $0) } }
            .sorted { ($0.1, GraphSimulation.name(of: $0.0).count, $0.0) < ($1.1, GraphSimulation.name(of: $1.0).count, $1.0) }
            .map(\.0).prefix(12))
    }

    private static func flatten(_ items: [VaultItem]) -> [VaultItem] { items.flatMap { [$0] + flatten($0.children ?? []) } }

    private var switcher: some View {
        let hits = switchHits
        return VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "doc.text.magnifyingglass").foregroundStyle(Desk.faint)
                TextField(t("Open a note …", "Notiz öffnen …"), text: $switchQuery).textFieldStyle(.plain).font(.system(size: 15))
                    .focused($switchFocused)
                    .onSubmit { if hits.indices.contains(switchIndex) { pickSwitch(hits[switchIndex]) } }
                    .onKeyPress(.downArrow) { switchIndex = min(switchIndex + 1, max(hits.count - 1, 0)); return .handled }
                    .onKeyPress(.upArrow) { switchIndex = max(switchIndex - 1, 0); return .handled }
                    .onKeyPress(.escape) { closeSwitch(); return .handled }
                    .onChange(of: switchQuery) { _, _ in switchIndex = 0 }
            }.padding(.horizontal, 14).frame(height: 46)
            if !hits.isEmpty { Rectangle().fill(Desk.rule).frame(height: 1) }
            ForEach(Array(hits.enumerated()), id: \.element) { index, path in
                Button { pickSwitch(path) } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "doc.text").font(.system(size: 12)).foregroundStyle(Desk.faint)
                        Text(GraphSimulation.name(of: path)).font(.system(size: 13.5, weight: .medium)).foregroundStyle(Desk.text)
                        Spacer(minLength: 8)
                        Text((path as NSString).deletingLastPathComponent).font(.system(size: 11.5)).foregroundStyle(Desk.faint).lineLimit(1)
                    }
                    .padding(.horizontal, 14).frame(height: 34)
                    .background(index == switchIndex ? Desk.selected : .clear).contentShape(Rectangle())
                }.buttonStyle(.plain)
            }
        }
        .frame(width: 520)
        .background(Desk.dialog, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Desk.edge) }
        .shadow(color: .black.opacity(0.45), radius: 24, y: 10)
        // The caret goes into the switcher once it is on screen (a focus set in the same moment it appears is lost).
        .task {
            searchFocused = false
            try? await Task.sleep(for: .milliseconds(60))
            switchFocused = true
        }
        // A click beside it closes it.
        .background { Color.black.opacity(0.001).frame(width: 4000, height: 4000).onTapGesture { closeSwitch() } }
    }

    private func pickSwitch(_ path: String) {
        closeSwitch()
        mode = .files
        open(path)
    }

    private func closeSwitch() { withAnimation(.easeOut(duration: 0.12)) { switching = false } }

    // MARK: Sidebar

    private var sidebar: some View {
        VStack(spacing: 0) {
            HStack(spacing: 2) {
                tool("square.and.pencil", t("New note", "Neue Notiz")) { newNote(in: currentFolder) }
                tool("folder.badge.plus", t("New folder", "Neuer Ordner")) { newFolder(in: currentFolder) }
                Spacer()
                tool("arrow.down.right.and.arrow.up.left", t("Fold all", "Alles einklappen")) { withAnimation(.easeOut(duration: 0.15)) { expanded = [] } }
            }.padding(.horizontal, 10).frame(height: 40)
            if let problem {
                Text(problem).font(.system(size: 11.5)).foregroundStyle(Desk.warning).padding(.horizontal, 14).padding(.bottom, 6)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 1) {
                    if query.trimmingCharacters(in: .whitespaces).isEmpty {
                        ForEach(vault.scan.tree) { item in tree(item, depth: 0) }
                    } else {
                        results
                    }
                }.padding(.horizontal, 8).padding(.bottom, 16)
            }
            // Dropped on the empty space: to the top level.
            .dropDestination(for: String.self) { paths, _ in moveInto("", paths) }
            if vault.scan.truncated {
                Text(t("Only the first \(VaultFile.maxFiles) files are shown.", "Nur die ersten \(VaultFile.maxFiles) Dateien werden gezeigt."))
                    .font(.system(size: 11)).foregroundStyle(Desk.faint).padding(10)
            }
        }
    }

    private struct SearchKey: Equatable { let query: String; let generation: Int }

    private func search() async {
        let query = query.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { found = nil; return }
        try? await Task.sleep(for: .milliseconds(150))
        guard !Task.isCancelled else { return }
        let notes = vault.scan.notes
        let work = Task.detached(priority: .userInitiated) { Vault.search(query, in: notes) }
        let hits = await withTaskCancellationHandler { await work.value } onCancel: { work.cancel() }
        guard !Task.isCancelled else { return }
        found = (query, hits)
    }

    private var results: some View {
        let hits = found?.hits ?? []
        return Group {
            if hits.isEmpty, found?.query == query.trimmingCharacters(in: .whitespaces) {
                Text(t("Nothing found.", "Nichts gefunden.")).font(.system(size: 12.5)).foregroundStyle(Desk.faint).padding(10)
            }
            ForEach(hits, id: \.path) { hit in
                Button { open(hit.path) } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(GraphSimulation.name(of: hit.path)).font(.system(size: 13, weight: .medium)).foregroundStyle(Desk.text)
                        Text(hit.line ?? (hit.path as NSString).deletingLastPathComponent).font(.system(size: 11.5)).foregroundStyle(Desk.faint).lineLimit(2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 10).padding(.vertical, 6)
                    .background(current == hit.path ? Desk.selected : .clear, in: RoundedRectangle(cornerRadius: 8)).contentShape(Rectangle())
                }.buttonStyle(.press)
            }
        }
    }

    private func tree(_ item: VaultItem, depth: Int) -> AnyView {
        let open = expanded.contains(item.path)
        let row = HStack(spacing: 6) {
            if item.isFolder {
                Image(systemName: "chevron.right").font(.system(size: 9, weight: .bold)).foregroundStyle(Desk.faint)
                    .rotationEffect(.degrees(open ? 90 : 0)).frame(width: 12)
            } else {
                Image(systemName: item.isMarkdown ? "doc.text" : "doc").font(.system(size: 11)).foregroundStyle(Desk.faint).frame(width: 12)
            }
            if renaming == item.path {
                TextField("", text: $newName).textFieldStyle(.plain).font(.system(size: 13)).onSubmit { commitRename(item) }
                    .onExitCommand { renaming = nil }
            } else {
                Text(item.name).font(.system(size: 13, weight: item.isFolder ? .medium : .regular))
                    .foregroundStyle(item.isFolder ? Desk.text : (current == item.path ? Desk.text : Desk.dim)).lineLimit(1).truncationMode(.middle)
            }
            Spacer(minLength: 0)
        }
        .padding(.leading, CGFloat(depth) * 14 + 6).padding(.trailing, 6).frame(height: 28)
        .background {
            RoundedRectangle(cornerRadius: 7).fill(current == item.path ? Desk.selected : dropTarget == item.path ? Desk.accent.opacity(0.18) : .clear)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if item.isFolder {
                withAnimation(.easeOut(duration: 0.15)) { if open { expanded.remove(item.path) } else { expanded.insert(item.path) } }
            } else if item.isMarkdown {
                self.open(item.path)
            } else {
                NSWorkspace.shared.open(item.url)
            }
        }
        .draggable(item.path)
        .contextMenu { menu(for: item) }
        let content = VStack(alignment: .leading, spacing: 1) {
            if item.isFolder {
                row.dropDestination(for: String.self) { paths, _ in moveInto(item.path, paths) } isTargeted: { inside in
                    dropTarget = inside ? item.path : (dropTarget == item.path ? nil : dropTarget)
                }
            } else {
                row
            }
            if item.isFolder, open {
                ForEach(item.children ?? []) { child in tree(child, depth: depth + 1) }
            }
        }
        return AnyView(content)
    }

    @ViewBuilder private func menu(for item: VaultItem) -> some View {
        let folder = item.isFolder ? item.path : (item.path as NSString).deletingLastPathComponent
        Button(t("New note here", "Neue Notiz hier")) { newNote(in: folder) }
        Button(t("New folder here", "Neuer Ordner hier")) { newFolder(in: folder) }
        Divider()
        Button(t("Rename", "Umbenennen")) { newName = item.name; renaming = item.path }
        Button(t("Show in Finder", "Im Finder zeigen")) { NSWorkspace.shared.activateFileViewerSelecting([item.url]) }
        Divider()
        Button(t("Move to Trash", "In den Papierkorb"), role: .destructive) { trash(item) }
    }

    private func tool(_ symbol: String, _ help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 13, weight: .medium)).foregroundStyle(Desk.dim).frame(width: 28, height: 28).contentShape(Rectangle())
        }.buttonStyle(.press).help(help).accessibilityLabel(help)
    }

    private var empty: some View {
        VStack(spacing: 10) {
            Image(systemName: "doc.text").font(.system(size: 26, weight: .light)).foregroundStyle(Desk.faint)
            Text(vault.scan.notes.isEmpty ? t("No notes yet.", "Noch keine Notizen.") : t("Choose a note on the left.", "Wähl links eine Notiz."))
                .font(.system(size: 13.5)).foregroundStyle(Desk.dim)
            Button(t("New note", "Neue Notiz")) { newNote(in: currentFolder) }.buttonStyle(.pill)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: Actions

    /// The folder of the open note: new things go there.
    private var currentFolder: String { current.map { ($0 as NSString).deletingLastPathComponent } ?? "" }

    private func open(_ path: String) {
        guard path != current else { return }
        if let current { history.append(current); if history.count > 100 { history.removeFirst() } }
        ahead = []
        current = path
        reveal(path)
    }

    private func goBack() {
        guard let previous = history.popLast() else { return }
        if let current { ahead.append(current) }
        current = previous
        reveal(previous)
    }

    private func goForward() {
        guard let next = ahead.popLast() else { return }
        if let current { history.append(current) }
        current = next
        reveal(next)
    }

    /// The folders above a note open, so it can be seen in the tree.
    private func reveal(_ path: String) {
        var parts = path.split(separator: "/").map(String.init).dropLast()
        while !parts.isEmpty { expanded.insert(parts.joined(separator: "/")); parts.removeLast() }
    }

    /// Today's daily note, made from the template if it is not there yet.
    private func openToday() {
        let path = VaultLayout.dailyPath(in: vault.root)
        do {
            if vault.scan.notes[path] == nil, !FileManager.default.fileExists(atPath: try vault.url(for: path).path) {
                let folder = (path as NSString).deletingLastPathComponent
                try FileManager.default.createDirectory(at: try vault.url(for: folder), withIntermediateDirectories: true)
                try vault.create(VaultLayout.dailyTemplate(), at: path)
                Task { await vault.refresh() }
            }
            mode = .files
            open(path)
            problem = nil
        } catch { problem = error.localizedDescription }
    }

    private func newNote(in folder: String) {
        do {
            let path = try vault.createNote(in: folder, title: t("Untitled", "Unbenannt"))
            if !folder.isEmpty { expanded.insert(folder) }
            open(path)
            problem = nil
        } catch { problem = error.localizedDescription }
    }

    private func newFolder(in folder: String) {
        do {
            let path = try vault.createFolder(in: folder, name: t("New folder", "Neuer Ordner"))
            if !folder.isEmpty { expanded.insert(folder) }
            newName = (path as NSString).lastPathComponent
            renaming = path
            problem = nil
        } catch { problem = error.localizedDescription }
    }

    private func commitRename(_ item: VaultItem) {
        defer { renaming = nil }
        let clean = VaultFile.safeName(newName)
        guard !clean.isEmpty, clean != item.name else { return }
        let folder = (item.path as NSString).deletingLastPathComponent
        let target = (folder.isEmpty ? "" : folder + "/") + clean + (item.isMarkdown ? ".md" : (item.isFolder ? "" : "." + item.url.pathExtension))
        do {
            let moved = try vault.move(item.path, to: target)
            follow(item.path, to: moved)
            problem = nil
        } catch { problem = error.localizedDescription }
    }

    private func moveInto(_ folder: String, _ paths: [String]) -> Bool {
        var moved = false
        for path in paths where vault.scan.notes[path] != nil || vault.scan.tree.contains(where: { $0.path == path }) || path.contains("/") {
            let target = (folder.isEmpty ? "" : folder + "/") + (path as NSString).lastPathComponent
            guard target != path, (path as NSString).deletingLastPathComponent != folder else { continue }
            do { follow(path, to: try vault.move(path, to: target)); moved = true; problem = nil }
            catch { problem = error.localizedDescription }
        }
        if moved, !folder.isEmpty { expanded.insert(folder) }
        dropTarget = nil
        return moved
    }

    /// The open note (and the history) follow a renamed or moved note or folder.
    private func follow(_ old: String, to new: String) {
        func moved(_ path: String) -> String { path == old ? new : path.hasPrefix(old + "/") ? new + path.dropFirst(old.count) : path }
        current = current.map(moved)
        history = history.map(moved)
        ahead = ahead.map(moved)
    }

    private func trash(_ item: VaultItem) {
        do {
            try vault.trash(item.path)
            if let current, current == item.path || current.hasPrefix(item.path + "/") { self.current = nil }
            problem = nil
        } catch { problem = error.localizedDescription }
    }
}
