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
    @State private var expanded = Set<String>()
    @State private var renaming: String?
    @State private var newName = ""
    @State private var problem: String?
    @State private var showSettings = false
    @State private var dropTarget: String?
    @ObservedObject private var keeper = MemoryKeeper.shared

    enum Mode: String, CaseIterable { case files, graph }

    init(folder: URL, close: @escaping () -> Void) {
        self.close = close
        _vault = StateObject(wrappedValue: Vault(root: folder))
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Rectangle().fill(Desk.rule).frame(height: 1)
            // A line that looked like a password or key was taken out of a note lately: said once, quietly.
            if let notice = keeper.removed.first, notice.date > Date().addingTimeInterval(-3600) {
                HStack(spacing: 8) {
                    Image(systemName: "lock.shield").foregroundStyle(Desk.success)
                    Text(t("Mochi took a line that looked like a password or key out of “\(notice.note)”. The version before is under Earlier versions.",
                           "Mochi hat aus „\(notice.note)“ eine Zeile entfernt, die wie ein Passwort oder Schlüssel aussah. Die Version davor liegt unter Frühere Versionen."))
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
                                   back: history.isEmpty ? nil : goBack, forward: ahead.isEmpty ? nil : goForward)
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
        .task {
            await vault.refresh()
            vault.watch()
            if current == nil { current = start }
            if let current { reveal(current) }
        }
        .onDisappear { vault.stopWatching() }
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
        HStack(spacing: 12) {
            Image(systemName: "brain").font(.system(size: 15, weight: .semibold)).foregroundStyle(Desk.accent)
                .frame(width: 32, height: 32).background(Desk.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 9))
            Text(t("Memory", "Gedächtnis")).font(.system(size: 17, weight: .semibold))
            PillPicker(selection: $mode, options: [(Mode.files, t("Files", "Dateien")), (Mode.graph, t("Net", "Netz"))])
                .fixedSize()
            Spacer(minLength: 10)
            Button(action: openToday) {
                Label(t("Today", "Heute"), systemImage: "calendar").font(.system(size: 12.5, weight: .medium))
                    .padding(.horizontal, 11).frame(height: 30).background(Desk.card, in: Capsule()).overlay { Capsule().strokeBorder(Desk.edge) }
            }.buttonStyle(.press).help(t("Today's daily note: what you and your agents did today", "Die Tagesnotiz von heute: was du und deine Agenten heute gemacht habt"))
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass").font(.system(size: 12)).foregroundStyle(Desk.faint)
                TextField(t("Search notes", "Notizen durchsuchen"), text: $query).textFieldStyle(.plain).font(.system(size: 13))
                    .onSubmit { if mode == .graph { mode = .files } }
            }.padding(.horizontal, 10).frame(width: 220, height: 30).field(8)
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
                Image(systemName: "ellipsis").font(.system(size: 14, weight: .semibold)).foregroundStyle(Desk.dim).frame(width: 30, height: 30)
            }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
            Button(action: close) {
                Image(systemName: "xmark").font(.system(size: 12, weight: .semibold)).foregroundStyle(Desk.dim).frame(width: 30, height: 30).contentShape(Rectangle())
            }.buttonStyle(.press).help(t("Close", "Schließen")).keyboardShortcut(.cancelAction)
        }
        .padding(.horizontal, 18).frame(height: 58)
    }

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

    private var results: some View {
        let hits = Vault.search(query, in: vault.scan.notes)
        return Group {
            if hits.isEmpty {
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
        let path = VaultLayout.dailyPath()
        do {
            if vault.scan.notes[path] == nil, !FileManager.default.fileExists(atPath: try vault.url(for: path).path) {
                let folder = (path as NSString).deletingLastPathComponent
                try FileManager.default.createDirectory(at: try vault.url(for: folder), withIntermediateDirectories: true)
                try vault.save(VaultLayout.dailyTemplate(), to: path)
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
