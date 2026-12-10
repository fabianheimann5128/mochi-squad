import AppKit
import SwiftUI

/// The Markdown of a note, written and shown in one place: headings grow, bold and italic show as such, code is set
/// apart, [[links]] are coloured and open with a click, %%comments%% stay quiet. The marks themselves stay visible
/// but faint, so what is written is always what is saved. After "[[" the names of the vault's notes are offered.
struct MarkdownEditor: NSViewRepresentable {
    @Binding var text: String
    /// Names of the notes, for the suggestions after "[[".
    let names: [String]
    let open: (String) -> Void
    /// A click on a #tag: every note with it.
    var tag: (String) -> Void = { _ in }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.drawsBackground = false
        scroll.borderType = .noBorder
        let view = NoteTextView()
        view.delegate = context.coordinator
        view.coordinator = context.coordinator
        view.isRichText = false
        view.allowsUndo = true
        view.drawsBackground = false
        view.isAutomaticQuoteSubstitutionEnabled = false
        view.isAutomaticDashSubstitutionEnabled = false
        view.isAutomaticTextReplacementEnabled = false
        view.textContainerInset = NSSize(width: 0, height: 8)
        view.font = MarkdownStyle.body
        view.textColor = MarkdownStyle.text
        view.insertionPointColor = NSColor(Desk.accent)
        view.linkTextAttributes = [.foregroundColor: MarkdownStyle.link, .cursor: NSCursor.pointingHand]
        view.isVerticallyResizable = true
        view.isHorizontallyResizable = false
        view.autoresizingMask = [.width]
        view.textContainer?.widthTracksTextView = true
        view.textContainer?.lineFragmentPadding = 0
        view.string = text
        scroll.documentView = view
        context.coordinator.view = view
        context.coordinator.restyle()
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        context.coordinator.parent = self
        guard let view = context.coordinator.view, view.string != text else { return }
        // A note opened (or changed outside): its text replaces what is shown, the caret goes to the start.
        view.string = text
        view.setSelectedRange(NSRange(location: 0, length: 0))
        context.coordinator.restyle()
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: MarkdownEditor
        weak var view: NoteTextView?
        init(_ parent: MarkdownEditor) { self.parent = parent }

        func textDidChange(_ notification: Notification) {
            guard let view else { return }
            parent.text = view.string
            restyle()
            view.offerLinksIfOpened()
        }

        func textView(_ textView: NSTextView, clickedOnLink link: Any, at charIndex: Int) -> Bool {
            // A note link carries its target as text ("note:Name"); web links are URLs and open in the browser.
            guard let value = link as? String else { return false }
            if value.hasPrefix("note:") { parent.open(String(value.dropFirst(5))); return true }
            if value.hasPrefix("tag:") { parent.tag(String(value.dropFirst(4))); return true }
            return false
        }

        func textView(_ textView: NSTextView, completions words: [String], forPartialWordRange charRange: NSRange, indexOfSelectedItem index: UnsafeMutablePointer<Int>?) -> [String] {
            let typed = (textView.string as NSString).substring(with: charRange).lowercased()
            let found = parent.names.filter { typed.isEmpty || $0.lowercased().contains(typed) }
            return Array(found.sorted { a, b in
                let ap = a.lowercased().hasPrefix(typed), bp = b.lowercased().hasPrefix(typed)
                return ap != bp ? ap : a.localizedStandardCompare(b) == .orderedAscending
            }.prefix(40))
        }

        /// Styles the whole text anew: cheap for notes of memory size, and always right.
        func restyle() {
            guard let view, let storage = view.textStorage else { return }
            let selection = view.selectedRanges
            storage.beginEditing()
            MarkdownStyle.apply(to: storage)
            storage.endEditing()
            view.selectedRanges = selection
            view.typingAttributes = [.font: MarkdownStyle.body, .foregroundColor: MarkdownStyle.text, .paragraphStyle: MarkdownStyle.paragraph]
        }
    }
}

/// The text view of a note: completes "[[" with note names and closes the link with "]]".
final class NoteTextView: NSTextView {
    weak var coordinator: MarkdownEditor.Coordinator?

    /// The name typed after an open "[[" on this line, up to the caret.
    override var rangeForUserCompletion: NSRange {
        guard let open = openLink() else { return super.rangeForUserCompletion }
        return open
    }

    private func openLink() -> NSRange? {
        let caret = selectedRange().location
        let text = string as NSString
        let lineStart = text.lineRange(for: NSRange(location: caret, length: 0)).location
        let before = text.substring(with: NSRange(location: lineStart, length: caret - lineStart))
        guard let start = before.range(of: "[[", options: .backwards) else { return nil }
        let after = before[start.upperBound...]
        guard !after.contains("]"), !after.contains("|"), !after.contains("#") else { return nil }
        let location = lineStart + (before.utf16.distance(from: before.startIndex, to: start.upperBound))
        return NSRange(location: location, length: caret - location)
    }

    /// While the list is open (its suggestion stands in the text): typing does not open it again.
    private var completing = false

    /// While a "[[" is open on the line: the names show by themselves and follow each letter typed.
    func offerLinksIfOpened() {
        guard !completing, selectedRange().length == 0, openLink() != nil else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self, !self.completing, self.openLink() != nil else { return }
            self.complete(nil)
        }
    }

    override func insertCompletion(_ word: String, forPartialWordRange charRange: NSRange, movement: Int, isFinal flag: Bool) {
        completing = !flag
        super.insertCompletion(word, forPartialWordRange: charRange, movement: movement, isFinal: flag)
        // Only a name really chosen (↩ or ⇥) closes the link; typing on or Esc leaves the text as typed.
        guard flag, movement == NSReturnTextMovement || movement == NSTabTextMovement, openLink() != nil else { return }
        let caret = selectedRange().location, text = string as NSString
        let closed = caret + 2 <= text.length && text.substring(with: NSRange(location: caret, length: 2)) == "]]"
        if closed { setSelectedRange(NSRange(location: caret + 2, length: 0)) } else { insertText("]]", replacementRange: selectedRange()) }
    }
}

/// How Markdown looks while it is written.
enum MarkdownStyle {
    static let body = NSFont.systemFont(ofSize: 15)
    static let text = NSColor(white: 0.9, alpha: 1)
    static let faint = NSColor(white: 0.45, alpha: 1)
    static let link = NSColor(Desk.accent)
    static let code = NSFont.monospacedSystemFont(ofSize: 13.5, weight: .regular)
    static let paragraph: NSParagraphStyle = {
        let style = NSMutableParagraphStyle()
        style.lineSpacing = 4
        style.paragraphSpacing = 6
        return style
    }()

    nonisolated(unsafe) private static let patterns: [(NSRegularExpression, (NSTextStorage, NSTextCheckingResult) -> Void)] = {
        func regex(_ pattern: String, _ options: NSRegularExpression.Options = []) -> NSRegularExpression { try! NSRegularExpression(pattern: pattern, options: options) }
        return [
            // Headings: the line larger and bold, the hashes faint.
            (regex(#"^(#{1,6})\s+(.*)$"#, .anchorsMatchLines), { storage, match in
                let level = match.range(at: 1).length
                let size: CGFloat = [26, 21, 18, 16, 15, 15][level - 1]
                storage.addAttribute(.font, value: NSFont.systemFont(ofSize: size, weight: level <= 2 ? .bold : .semibold), range: match.range)
                storage.addAttribute(.foregroundColor, value: faint, range: match.range(at: 1))
            }),
            // Bold and italic.
            (regex(#"(\*\*|__)(?=\S)(.+?)(?<=\S)\1"#), { storage, match in
                storage.addAttribute(.font, value: NSFont.systemFont(ofSize: 15, weight: .bold), range: match.range(at: 2))
                storage.addAttribute(.foregroundColor, value: faint, range: NSRange(location: match.range.location, length: 2))
                storage.addAttribute(.foregroundColor, value: faint, range: NSRange(location: NSMaxRange(match.range) - 2, length: 2))
            }),
            (regex(#"(?<![\*_\w])([\*_])(?=\S)([^\*_\n]+?)(?<=\S)\1(?![\*_\w])"#), { storage, match in
                storage.addAttribute(.font, value: NSFontManager.shared.convert(body, toHaveTrait: .italicFontMask), range: match.range(at: 2))
            }),
            // Lists, quotes and tasks: their marks faint; a done task struck through.
            (regex(#"^(\s*)([-*+]|\d+\.)\s"#, .anchorsMatchLines), { storage, match in
                storage.addAttribute(.foregroundColor, value: NSColor(Desk.accent).withAlphaComponent(0.8), range: match.range(at: 2))
            }),
            (regex(#"^\s*[-*+]\s\[[xX]\]\s(.*)$"#, .anchorsMatchLines), { storage, match in
                storage.addAttributes([.strikethroughStyle: NSUnderlineStyle.single.rawValue, .foregroundColor: faint], range: match.range(at: 1))
            }),
            (regex(#"^>\s?.*$"#, .anchorsMatchLines), { storage, match in
                storage.addAttribute(.foregroundColor, value: NSColor(white: 0.7, alpha: 1), range: match.range)
            }),
            // Code.
            (regex(#"`[^`\n]+`"#), { storage, match in
                storage.addAttributes([.font: code, .backgroundColor: NSColor(white: 1, alpha: 0.07)], range: match.range)
            }),
            (regex(#"^(```|~~~).*?^(```|~~~)\s*$"#, [.anchorsMatchLines, .dotMatchesLineSeparators]), { storage, match in
                storage.addAttributes([.font: code, .foregroundColor: NSColor(white: 0.78, alpha: 1)], range: match.range)
            }),
            // Web links and [[note links]]: coloured, clickable.
            (regex(#"https?://[^\s\)\]>]+"#), { storage, match in
                if let url = URL(string: (storage.string as NSString).substring(with: match.range)) { storage.addAttribute(.link, value: url, range: match.range) }
            }),
            (regex(#"!?\[\[([^\[\]\|#\n]*)(#[^\[\]\|\n]*)?(\|[^\[\]\n]*)?\]\]"#), { storage, match in
                let target = (storage.string as NSString).substring(with: match.range(at: 1)).trimmingCharacters(in: .whitespaces)
                storage.addAttribute(.link, value: "note:" + target, range: match.range)
            }),
            // #tags (not headings, not inside words): coloured, a click finds every note with the tag.
            (regex(#"(?<![\w#&/])#([\p{L}\d_/-]*\p{L}[\p{L}\d_/-]*)"#), { storage, match in
                storage.addAttributes([.foregroundColor: NSColor(red: 0.62, green: 0.55, blue: 1, alpha: 1),
                                       .backgroundColor: NSColor(red: 0.62, green: 0.55, blue: 1, alpha: 0.14)], range: match.range)
                storage.addAttribute(.link, value: "tag:" + (storage.string as NSString).substring(with: match.range(at: 1)), range: match.range)
            }),
            // Obsidian comments (where Mochi notes who wrote a line): quiet and small.
            (regex(#"%%.*?%%"#, .dotMatchesLineSeparators), { storage, match in
                storage.addAttributes([.foregroundColor: NSColor(white: 0.32, alpha: 1), .font: NSFont.systemFont(ofSize: 10.5)], range: match.range)
                storage.removeAttribute(.link, range: match.range)
            }),
        ]
    }()

    static func apply(to storage: NSTextStorage) {
        let all = NSRange(location: 0, length: storage.length)
        storage.setAttributes([.font: body, .foregroundColor: text, .paragraphStyle: paragraph], range: all)
        for (regex, style) in patterns {
            for match in regex.matches(in: storage.string, range: all) { style(storage, match) }
        }
    }
}

/// One note on the page: where it lies, its name, its properties, its text and what links to it.
struct NoteEditor: View {
    @ObservedObject var vault: Vault
    let path: String
    let open: (String) -> Void
    let back: (() -> Void)?
    let forward: (() -> Void)?
    var searchTag: (String) -> Void = { _ in }

    @State private var body_ = ""
    @State private var properties = [(key: String, value: String)]()
    /// The properties block exactly as it was loaded: written back unchanged unless a property was edited.
    @State private var front = ""
    @State private var loaded: String?
    /// The text on disk as loaded or last saved here: a save goes through only while the file still holds it.
    @State private var saved = ""
    @State private var problem: String?
    /// Where the draft went when the note changed elsewhere while it was being written.
    @State private var conflict: String?
    @State private var draftID = UUID()
    @State private var title = ""
    @State private var showLinks = true
    @State private var saving: Task<Void, Never>?

    private var names: [String] {
        vault.scan.notes.keys.map { (($0 as NSString).lastPathComponent as NSString).deletingPathExtension }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            topBar
            VStack(alignment: .leading, spacing: 12) {
                TextField(t("Title", "Titel"), text: $title)
                    .textFieldStyle(.plain).font(.system(size: 28, weight: .bold))
                    .onSubmit(rename)
                PropertiesBlock(pairs: $properties) { scheduleSave() }
                if let problem {
                    Label(problem, systemImage: "exclamationmark.triangle.fill").font(.system(size: 12.5)).foregroundStyle(Desk.warning)
                }
                if let conflict {
                    HStack(spacing: 8) {
                        Label(t("This note was changed elsewhere while you were writing. It now shows that version; yours is kept as “\(GraphSimulation.name(of: conflict))”.",
                                "Diese Notiz wurde anderswo geändert, während du geschrieben hast. Sie zeigt jetzt diese Fassung; deine liegt als „\(GraphSimulation.name(of: conflict))“ daneben."),
                              systemImage: "arrow.triangle.branch")
                            .font(.system(size: 12.5)).foregroundStyle(Desk.warning).fixedSize(horizontal: false, vertical: true)
                        Button(t("Open", "Öffnen")) { open(conflict) }.buttonStyle(.pill)
                    }
                }
                MarkdownEditor(text: $body_, names: names, open: { target in
                    if let found = vault.resolve(target, from: path) { open(found) }
                    else if let made = try? vault.createNote(in: (path as NSString).deletingLastPathComponent, title: target) { open(made) }
                }, tag: searchTag)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(maxWidth: 760, maxHeight: .infinity, alignment: .topLeading)
            .padding(.horizontal, 40).padding(.top, 18)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            backlinks
        }
        .task(id: path) {
            // Moving, renaming or trashing in the tree saves this draft first, while it still belongs to its note.
            vault.holdDraft(draftID) { saveNow(); return loaded != path || compose() == saved }
            load()
        }
        // Changed outside (an agent, Obsidian) while nothing is unsaved here: the new text comes in.
        .onChange(of: vault.scan) { _, _ in reloadIfUntouched() }
        .onChange(of: body_) { _, _ in scheduleSave() }
        .onDisappear { saveNow(); vault.releaseDraft(draftID) }
    }

    private var topBar: some View {
        HStack(spacing: 6) {
            navButton("chevron.left", t("Back", "Zurück"), back)
            navButton("chevron.right", t("Forward", "Vorwärts"), forward)
            // Where the note lies: its folders, each one step.
            let folders = (path as NSString).deletingLastPathComponent.split(separator: "/").map(String.init)
            HStack(spacing: 4) {
                ForEach(Array(folders.enumerated()), id: \.offset) { _, folder in
                    Text(folder).foregroundStyle(Desk.faint)
                    Image(systemName: "chevron.compact.right").font(.system(size: 9)).foregroundStyle(Desk.faint)
                }
                Text(title.isEmpty ? (path as NSString).lastPathComponent : title).foregroundStyle(Desk.dim)
            }.font(.system(size: 12)).lineLimit(1).truncationMode(.head)
            Spacer()
            if saved != compose() {
                Text(t("Saving …", "Speichert …")).font(.system(size: 11.5)).foregroundStyle(Desk.faint)
            }
            history
        }
        .padding(.horizontal, 16).frame(height: 40)
    }

    /// Earlier versions of the note (kept before every change, by agents too): one click puts one back.
    private var history: some View {
        let url = try? vault.url(for: path)
        let versions = url.map { MemoryKeeper.shared.versions(of: $0) } ?? []
        return Menu {
            if versions.isEmpty { Text(t("No earlier versions yet", "Noch keine früheren Versionen")) }
            ForEach(versions.prefix(30)) { version in
                Button(version.date.formatted(.dateTime.day().month(.abbreviated).hour().minute())) {
                    guard let url else { return }
                    saveNow()
                    Task {
                        do { try await MemoryKeeper.shared.restore(version, to: url); read() } catch { problem = error.localizedDescription }
                    }
                }
            }
        } label: {
            Image(systemName: "clock.arrow.circlepath").font(.system(size: 12.5, weight: .medium)).foregroundStyle(Desk.dim).frame(width: 26, height: 26)
        }
        .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
        .help(t("Earlier versions", "Frühere Versionen"))
    }

    private func navButton(_ symbol: String, _ help: String, _ action: (() -> Void)?) -> some View {
        Button { action?() } label: {
            Image(systemName: symbol).font(.system(size: 12, weight: .semibold)).foregroundStyle(action == nil ? Desk.faint.opacity(0.5) : Desk.dim)
                .frame(width: 26, height: 26).contentShape(Rectangle())
        }.buttonStyle(.press).disabled(action == nil).help(help).accessibilityLabel(help)
    }

    /// The notes that link here: at the foot of the note, folded open, each one a click away.
    private var backlinks: some View {
        let from = vault.scan.backlinks[path] ?? []
        return VStack(alignment: .leading, spacing: 6) {
            Rectangle().fill(Desk.rule).frame(height: 1)
            Button { withAnimation(.easeOut(duration: 0.15)) { showLinks.toggle() } } label: {
                HStack(spacing: 6) {
                    Image(systemName: showLinks ? "chevron.down" : "chevron.right").font(.system(size: 9, weight: .bold))
                    Text(t("Linked from", "Verlinkt von")).font(.system(size: 12, weight: .semibold))
                    Text("\(from.count)").font(.system(size: 11.5)).foregroundStyle(Desk.faint)
                }.foregroundStyle(Desk.dim).contentShape(Rectangle())
            }.buttonStyle(.plain).padding(.horizontal, 40).padding(.top, 6)
            if showLinks {
                if from.isEmpty {
                    Text(t("No note links here yet.", "Noch keine Notiz verlinkt hierher."))
                        .font(.system(size: 12)).foregroundStyle(Desk.faint).padding(.horizontal, 40)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(from, id: \.self) { source in
                                Button { open(source) } label: {
                                    Label(((source as NSString).lastPathComponent as NSString).deletingPathExtension, systemImage: "link")
                                        .font(.system(size: 12)).foregroundStyle(Desk.text)
                                        .padding(.horizontal, 10).frame(height: 26).background(Desk.card, in: Capsule())
                                }.buttonStyle(.press).help(source)
                            }
                        }.padding(.horizontal, 40)
                    }
                }
            }
        }.padding(.bottom, 12)
    }

    // MARK: Loading and saving

    private func load() {
        saveNow()
        read()
    }

    /// The note as it is on disk now, replacing what is shown.
    private func read() {
        problem = nil
        do {
            let text = try vault.text(of: path)
            let parts = VaultFile.split(text)
            properties = VaultFile.properties(of: text).pairs
            front = parts.front
            body_ = parts.body
            saved = text
            loaded = path
            title = ((path as NSString).lastPathComponent as NSString).deletingPathExtension
        } catch {
            problem = error.localizedDescription
            loaded = nil
        }
    }

    /// The text to save: the properties block as loaded (or with the edited properties changed in it) and the body.
    /// An untouched note composes to exactly what was loaded, so it is never written.
    private func compose() -> String { VaultFile.updating(front: front, to: properties) + body_ }

    private func scheduleSave() {
        saving?.cancel()
        saving = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(600))
            guard !Task.isCancelled else { return }
            saveNow()
        }
    }

    private func saveNow() {
        guard loaded == path else { return }
        let text = compose()
        guard text != saved else { return }
        do {
            try vault.save(text, to: path, expecting: saved)
            saved = text
            problem = nil
        } catch Vault.Failure.changed {
            keepConflict(text)
        } catch Vault.Failure.notFound {
            keepConflict(text)
        } catch {
            problem = error.localizedDescription
        }
    }

    /// The note changed (or went) elsewhere since it was loaded: both versions stay. The draft becomes a note of its
    /// own beside it, the editor shows the note as it is now.
    private func keepConflict(_ text: String) {
        do {
            let copy = try vault.keepConflict(text, of: path)
            read()
            if loaded != path { loaded = nil }
            conflict = copy
        } catch {
            problem = error.localizedDescription
        }
    }

    private func reloadIfUntouched() {
        guard loaded == path, compose() == saved, let fresh = try? vault.text(of: path), fresh != saved else { return }
        load()
    }

    /// The title is the file's name: changing it renames the note, and links to it follow.
    private func rename() {
        let clean = VaultFile.safeName(title)
        let current = ((path as NSString).lastPathComponent as NSString).deletingPathExtension
        guard !clean.isEmpty, clean != current else { title = current; return }
        saveNow()
        let folder = (path as NSString).deletingLastPathComponent
        do { open(try vault.move(path, to: (folder.isEmpty ? "" : folder + "/") + clean + ".md")) }
        catch { problem = error.localizedDescription; title = current }
    }
}

/// The properties at the top of a note, as rows of name and value; "+ Property" adds one.
private struct PropertiesBlock: View {
    @Binding var pairs: [(key: String, value: String)]
    let changed: () -> Void
    @State private var hovered: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(Array(pairs.indices), id: \.self) { index in
                HStack(spacing: 10) {
                    Image(systemName: icon(pairs[index].key)).font(.system(size: 11)).foregroundStyle(Desk.faint).frame(width: 16)
                    TextField(t("name", "Name"), text: Binding(get: { pairs[index].key }, set: { pairs[index].key = $0; changed() }))
                        .textFieldStyle(.plain).font(.system(size: 13)).foregroundStyle(Desk.dim).frame(width: 120)
                    TextField(t("empty", "leer"), text: Binding(get: { pairs[index].value }, set: { pairs[index].value = $0; changed() }))
                        .textFieldStyle(.plain).font(.system(size: 13, weight: .medium))
                    Button { pairs.remove(at: index); changed() } label: {
                        Image(systemName: "xmark").font(.system(size: 9, weight: .bold)).foregroundStyle(Desk.faint).frame(width: 18, height: 18)
                    }.buttonStyle(.plain).opacity(hovered == index ? 1 : 0).help(t("Remove property", "Eigenschaft entfernen"))
                    .accessibilityLabel(t("Remove property", "Eigenschaft entfernen"))
                }
                .padding(.horizontal, 6).frame(height: 28)
                .background(hovered == index ? Desk.card : .clear, in: RoundedRectangle(cornerRadius: 6))
                .onHover { inside in hovered = inside ? index : (hovered == index ? nil : hovered) }
            }
            Button { pairs.append((key: "", value: "")); changed() } label: {
                Label(t("Add property", "Eigenschaft hinzufügen"), systemImage: "plus").font(.system(size: 12.5)).foregroundStyle(Desk.faint)
            }.buttonStyle(.plain).padding(.leading, 6).padding(.top, 2)
        }
    }

    private func icon(_ key: String) -> String {
        switch key.lowercased() {
        case "tags", "tag": return "tag"
        case "created", "date", "updated", "datum": return "calendar"
        case "status": return "circle.dashed"
        case "type", "typ": return "square.grid.2x2"
        default: return "text.alignleft"
        }
    }
}
