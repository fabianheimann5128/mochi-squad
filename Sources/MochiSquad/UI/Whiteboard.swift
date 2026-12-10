import AppKit
import AVKit
import Quartz
import SwiftUI
import WebKit

/// What the whiteboard shows: one file an agent made, beside the chat it belongs to.
struct BoardItem: Equatable, Identifiable {
    let file: URL
    var id: String { file.path }

    enum Kind: Equatable { case board, web, markdown, code, look }

    /// Web pages and SVG in a locked-down web view, Markdown as formatted text, code as plain text, and everything
    /// else Quick Look can draw (PDF, images, video, audio, Office and iWork documents, tables).
    var kind: Kind {
        if BoardDoc.isBoard(file) { return .board }
        let ext = file.pathExtension.lowercased()
        if ["html", "htm", "svg"].contains(ext) { return .web }
        if ["md", "markdown"].contains(ext) { return .markdown }
        if FileMentions.textTypes.contains(ext) || ["txt", "log"].contains(ext) { return .code }
        return .look
    }

    /// Files worth opening on the board by themselves when an agent names them: things one looks at, not configs.
    static let showTypes: Set<String> = ["html", "htm", "svg", "md", "markdown", "pdf", "png", "jpg", "jpeg", "gif", "webp", "heic",
                                         "mp4", "mov", "m4v", "docx", "pptx", "xlsx", "csv", "key", "pages", "numbers"]

    /// The newest file among those an answer named that is worth the board and was written in the last minutes.
    static func pick(_ files: [URL], now: Date = Date()) -> BoardItem? {
        let fresh = files.filter { file in
            guard showTypes.contains(file.pathExtension.lowercased()) || BoardDoc.isBoard(file),
                  let changed = (try? file.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate else { return false }
            return now.timeIntervalSince(changed) < 15 * 60
        }
        let newest = fresh.max { a, b in
            let da = (try? a.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? .distantPast
            let db = (try? b.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? .distantPast
            return da < db
        }
        return newest.map { BoardItem(file: $0) }
    }
}

/// The board beside the chat: a header with the file's name and actions, the file below, reloaded when it changes.
struct WhiteboardView: View {
    let item: BoardItem
    let close: () -> Void
    @State private var version = 0
    @State private var allowWeb = false
    @State private var missing = false

    var body: some View {
        if item.kind == .board {
            BoardScreen(item: item, close: close).id(item.file)
        } else {
            file
        }
    }

    private var file: some View {
        VStack(spacing: 0) {
            header
            Rectangle().fill(Desk.rule).frame(height: 1)
            ZStack {
                Desk.dialog
                if missing {
                    VStack(spacing: 8) {
                        Image(systemName: "doc.questionmark").font(.system(size: 26, weight: .light)).foregroundStyle(Desk.faint)
                        Text(t("The file is no longer there.", "Die Datei ist nicht mehr da.")).font(.system(size: 13)).foregroundStyle(Desk.dim)
                    }
                } else {
                    // Bound to the file: choosing another file builds a new view (a web view never keeps the old page).
                    content.id("\(item.file.path)#\(version)")
                }
            }
        }
        .background(Desk.dialog)
        .task(id: item.file) { await watch() }
        // Every file starts offline again; letting the internet in counts for the one page it was given for.
        .onChange(of: item.file) { allowWeb = false }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: item.file.path)).resizable().frame(width: 22, height: 22)
            VStack(alignment: .leading, spacing: 1) {
                Text(item.file.lastPathComponent).font(.system(size: 13.5, weight: .semibold)).lineLimit(1).truncationMode(.middle)
                Text(item.file.deletingLastPathComponent().path.replacingOccurrences(of: NSHomeDirectory(), with: "~"))
                    .font(.system(size: 11)).foregroundStyle(Desk.faint).lineLimit(1).truncationMode(.head)
            }
            .help(item.file.path)
            Spacer(minLength: 8)
            if item.kind == .web {
                Button { allowWeb.toggle(); version += 1 } label: {
                    Image(systemName: allowWeb ? "network" : "network.slash").font(.system(size: 13)).foregroundStyle(allowWeb ? Desk.accent : Desk.dim)
                        .frame(width: 28, height: 28).contentShape(Rectangle())
                }
                .buttonStyle(.press)
                .help(allowWeb ? t("Content from the internet is loaded. Click to block it.", "Inhalte aus dem Internet werden geladen. Klick sperrt sie.")
                               : t("Content from the internet is blocked (fonts, images, scripts from other sites). Click to load it.",
                                   "Inhalte aus dem Internet sind gesperrt (Schriften, Bilder, Skripte anderer Seiten). Klick lädt sie."))
                .accessibilityLabel(allowWeb ? t("Internet content loaded", "Internetinhalte geladen") : t("Internet content blocked", "Internetinhalte gesperrt"))
            }
            tool("arrow.clockwise", t("Reload", "Neu laden")) { version += 1 }
            tool("folder", t("Show in Finder", "Im Finder zeigen")) { NSWorkspace.shared.activateFileViewerSelecting([item.file]) }
            if FileMentions.mayOpen(item.file) {
                tool("arrow.up.forward.square", t("Open with default app", "Mit Standard-App öffnen")) { NSWorkspace.shared.open(item.file) }
            }
            tool("xmark", t("Close the whiteboard", "Whiteboard schließen"), action: close)
        }
        .padding(.horizontal, 14).frame(height: 54)
    }

    private func tool(_ symbol: String, _ help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 13, weight: .medium)).foregroundStyle(Desk.dim)
                .frame(width: 28, height: 28).contentShape(Rectangle())
        }
        .buttonStyle(.press).help(help).accessibilityLabel(help)
    }

    @ViewBuilder private var content: some View {
        switch item.kind {
        case .web: WebBoard(file: item.file, allowWeb: allowWeb)
        case .markdown: MarkdownBoard(file: item.file)
        case .code: CodeBoard(file: item.file)
        case .look, .board: LookBoard(file: item.file)
        }
    }

    /// Reloads when the agent writes the file again (checked once a second while the board is open).
    private func watch() async {
        var last = Self.stamp(item.file)
        missing = last == nil
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(1))
            let now = Self.stamp(item.file)
            if now != last {
                last = now
                missing = now == nil
                if now != nil { version += 1 }
            }
        }
    }

    private static func stamp(_ file: URL) -> String? {
        guard let values = try? file.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey]) else { return nil }
        return "\(values.contentModificationDate?.timeIntervalSince1970 ?? 0)-\(values.fileSize ?? 0)"
    }
}

// MARK: - Web pages

/// A web page an agent built, in a web view of its own: no cookies or storage shared with anything, reading only the
/// page's own folder, every link that leaves the page opened in the browser instead, and nothing from the internet
/// unless the user lets it in with the button above.
private struct WebBoard: NSViewRepresentable {
    let file: URL
    let allowWeb: Bool

    final class Coordinator: NSObject, WKNavigationDelegate {
        let file: URL
        init(file: URL) { self.file = file }
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy) -> Void) {
            guard let url = action.request.url else { decisionHandler(.cancel); return }
            // The page itself, its anchors and frames from its own folder stay; a clicked link to the web opens in the browser.
            if BoardLinks.staysInside(url, folder: file.deletingLastPathComponent()) { decisionHandler(.allow); return }
            let clicked = (webView as? BoardWebView)?.userJustActed ?? false
            if BoardLinks.opensInBrowser(url, type: action.navigationType, userJustActed: clicked) {
                NSWorkspace.shared.open(url)
            }
            decisionHandler(action.targetFrame?.isMainFrame == false && BoardLinks.web(url) ? .allow : .cancel)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(file: file) }

    func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        // SVG never needs scripts; a page may.
        configuration.defaultWebpagePreferences.allowsContentJavaScript = file.pathExtension.lowercased() != "svg"
        let view = BoardWebView(frame: .zero, configuration: configuration)
        view.navigationDelegate = context.coordinator
        view.setValue(false, forKey: "drawsBackground")
        let load = { view.loadFileURL(file, allowingReadAccessTo: file.deletingLastPathComponent()) }
        if allowWeb {
            load()
        } else {
            // Every request to the network is refused before it leaves the Mac.
            let rules = #"[{"trigger":{"url-filter":"^(https?|wss?|ftp)://"},"action":{"type":"block"}}]"#
            WKContentRuleListStore.default().compileContentRuleList(forIdentifier: "mochi-board-offline", encodedContentRuleList: rules) { list, _ in
                // Fails closed: without a working block the page is not opened at all.
                guard let list else { view.loadHTMLString(Self.blockFailed, baseURL: nil); return }
                view.configuration.userContentController.add(list)
                load()
            }
        }
        return view
    }

    func updateNSView(_ view: WKWebView, context: Context) {}

    /// Shown instead of the page when the network block could not be set up.
    static var blockFailed: String {
        let text = t("The page was not opened: blocking content from the internet did not work. Use the network button above to open it with internet access, or open it again later.",
                     "Die Seite wurde nicht geöffnet: Inhalte aus dem Internet ließen sich nicht sperren. Mit dem Netz-Knopf oben öffnest du sie mit Internetzugang, oder versuch es später noch einmal.")
        return "<html><body style=\"font:13px -apple-system;color:#999;padding:24px\">\(text)</body></html>"
    }
}

/// The web view of a board page. It notes the user's own clicks and key presses: a script on the page cannot make
/// those, so a link opens in the browser only right after one of them.
final class BoardWebView: WKWebView {
    private var acted = Date.distantPast

    /// The user clicked or pressed a key in the page within the last second.
    var userJustActed: Bool { Date().timeIntervalSince(acted) < 1 }

    override func mouseDown(with event: NSEvent) { acted = Date(); super.mouseDown(with: event) }
    override func mouseUp(with event: NSEvent) { acted = Date(); super.mouseUp(with: event) }
    override func otherMouseUp(with event: NSEvent) { acted = Date(); super.otherMouseUp(with: event) }
    override func keyDown(with event: NSEvent) { acted = Date(); super.keyDown(with: event) }
}

/// Which navigations of a board page are let through, and which links leave for the browser.
enum BoardLinks {
    static func web(_ url: URL) -> Bool { ["http", "https"].contains(url.scheme?.lowercased() ?? "") }

    /// A file in the page's own folder (the page, its anchors, its frames), not one beside the folder that merely starts
    /// with the same name ("Board" and "Board copy").
    static func staysInside(_ url: URL, folder: URL) -> Bool {
        url.isFileURL && url.standardizedFileURL.path.hasPrefix(folder.standardizedFileURL.path + "/")
    }

    /// Only a web link the user really clicked (or chose with the keyboard) opens in the browser: a link the page's
    /// script "clicks" or a page that sends itself elsewhere opens nothing.
    static func opensInBrowser(_ url: URL, type: WKNavigationType, userJustActed: Bool) -> Bool {
        web(url) && type == .linkActivated && userJustActed
    }
}

// MARK: - Markdown and code

/// Markdown as a document: headings, lists, quotes, code blocks and inline formatting, selectable.
struct MarkdownBoard: View {
    let file: URL
    @State private var blocks = [Block]()

    struct Block: Identifiable {
        enum Style { case h1, h2, h3, paragraph, bullet, numbered, quote, code, rule }
        let id: Int
        let style: Style
        let text: String
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(blocks) { block in view(block) }
            }
            .textSelection(.enabled)
            .padding(.horizontal, 32).padding(.vertical, 26).frame(maxWidth: 760, alignment: .leading).frame(maxWidth: .infinity)
        }
        .task(id: file) { blocks = Self.parse(TextHead.whole(file) ?? "") }
    }

    @ViewBuilder private func view(_ block: Block) -> some View {
        switch block.style {
        case .h1: inline(block.text).font(.system(size: 26, weight: .bold)).padding(.top, 8)
        case .h2: inline(block.text).font(.system(size: 20, weight: .bold)).padding(.top, 6)
        case .h3: inline(block.text).font(.system(size: 16, weight: .semibold)).padding(.top, 4)
        case .paragraph: inline(block.text).font(.system(size: 14)).lineSpacing(4)
        case .bullet:
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("•").foregroundStyle(Desk.faint)
                inline(block.text).font(.system(size: 14)).lineSpacing(3)
            }
        case .numbered:
            inline(block.text).font(.system(size: 14)).lineSpacing(3).padding(.leading, 2)
        case .quote:
            inline(block.text).font(.system(size: 14)).foregroundStyle(Desk.dim).padding(.leading, 12)
                .overlay(alignment: .leading) { Rectangle().fill(Desk.accent.opacity(0.6)).frame(width: 3) }
        case .code:
            Text(block.text).font(.system(size: 12.5, design: .monospaced)).frame(maxWidth: .infinity, alignment: .leading)
                .padding(12).background(Desk.canvas, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        case .rule: Rectangle().fill(Desk.rule).frame(height: 1).padding(.vertical, 6)
        }
    }

    private func inline(_ text: String) -> Text {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        return Text((try? AttributedString(markdown: text, options: options)) ?? AttributedString(text)).foregroundColor(Desk.text)
    }

    static func parse(_ text: String) -> [Block] {
        var blocks = [Block](), paragraph = [String](), code: [String]?
        func add(_ style: Block.Style, _ text: String) { blocks.append(Block(id: blocks.count, style: style, text: text)) }
        func flush() { if !paragraph.isEmpty { add(.paragraph, paragraph.joined(separator: " ")); paragraph = [] } }
        var lines = text.components(separatedBy: "\n")
        // Front matter is the file's properties, not its text.
        if lines.first == "---", let end = lines.dropFirst().firstIndex(of: "---") { lines.removeSubrange(0...end) }
        for raw in lines {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("```") {
                if let open = code { add(.code, open.joined(separator: "\n")); code = nil } else { flush(); code = [] }
                continue
            }
            if code != nil { code?.append(raw); continue }
            if line.isEmpty { flush(); continue }
            if line.hasPrefix("### ") { flush(); add(.h3, String(line.dropFirst(4))) }
            else if line.hasPrefix("## ") { flush(); add(.h2, String(line.dropFirst(3))) }
            else if line.hasPrefix("# ") { flush(); add(.h1, String(line.dropFirst(2))) }
            else if ["- ", "* ", "+ "].contains(where: line.hasPrefix) { flush(); add(.bullet, String(line.dropFirst(2))) }
            else if let range = line.range(of: #"^\d+[.)] "#, options: .regularExpression) { flush(); add(.numbered, line[range].trimmingCharacters(in: .whitespaces) + " " + line[range.upperBound...]) }
            else if line.hasPrefix("> ") { flush(); add(.quote, String(line.dropFirst(2))) }
            else if ["---", "***", "___"].contains(line) { flush(); add(.rule, "") }
            else { paragraph.append(line) }
        }
        if let open = code { add(.code, open.joined(separator: "\n")) }
        flush()
        return blocks
    }
}

/// Code and plain text, as it is, in a monospaced font.
private struct CodeBoard: View {
    let file: URL
    @State private var text = ""
    var body: some View {
        ScrollView([.vertical, .horizontal]) {
            Text(text).font(.system(size: 12.5, design: .monospaced)).foregroundStyle(Desk.text).textSelection(.enabled)
                .padding(20).frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .task(id: file) { text = TextHead.whole(file) ?? "" }
    }
}

extension TextHead {
    /// A text file whole, up to 2 MB (the board shows more than the chat's preview).
    static func whole(_ file: URL) -> String? {
        guard let data = AppPaths.readSmallFile(file, limit: 2 * 1024 * 1024) else { return nil }
        return String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1)
    }
}

// MARK: - Everything Quick Look can draw

private struct LookBoard: NSViewRepresentable {
    let file: URL
    func makeNSView(context: Context) -> QLPreviewView {
        let view = QLPreviewView(frame: .zero, style: .normal)!
        view.autostarts = true
        view.previewItem = file as NSURL
        return view
    }
    func updateNSView(_ view: QLPreviewView, context: Context) {
        if (view.previewItem as? NSURL) as URL? != file { view.previewItem = file as NSURL }
    }
    static func dismantleNSView(_ view: QLPreviewView, coordinator: ()) { view.close() }
}

// MARK: - Opening

/// Puts a file on the whiteboard. `automatic` is a file an agent just named; the user's click is not automatic.
struct BoardOpener {
    let open: (BoardItem, _ automatic: Bool) -> Void
    func callAsFunction(_ file: URL, automatic: Bool = false) { open(BoardItem(file: file), automatic) }
}

private struct BoardOpenerKey: EnvironmentKey { static let defaultValue: BoardOpener? = nil }
extension EnvironmentValues {
    var openOnBoard: BoardOpener? {
        get { self[BoardOpenerKey.self] }
        set { self[BoardOpenerKey.self] = newValue }
    }
}

/// After a fresh answer: the newest file it names that is worth looking at goes on the board.
enum BoardAutoOpen {
    @MainActor static func consider(_ mentions: [String], bases: [URL], opener: BoardOpener?) {
        guard let opener, !mentions.isEmpty else { return }
        Task {
            let found = await PreviewCache.shared.lookup(mentions, bases: bases)
            if let item = BoardItem.pick(found.files) { opener(item.file, automatic: true) }
        }
    }
}

// MARK: - Split

enum BoardLayout {
    static let minChat: CGFloat = 360
    static let minBoard: CGFloat = 340
    /// Below this width chat and board no longer fit side by side: the chat goes above the board.
    static let sideBySide: CGFloat = minChat + minBoard + 9
    static let minChatHeight: CGFloat = 300
    static let minBoardHeight: CGFloat = 260
}

/// True while the border between chat and whiteboard is being dragged: the board then keeps its zoom and only
/// re-centres, instead of fitting itself anew for every frame of the drag.
private struct BoardResizingKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues {
    var boardResizing: Bool {
        get { self[BoardResizingKey.self] }
        set { self[BoardResizingKey.self] = newValue }
    }
}

/// Chat on the left, whiteboard on the right, a handle between them to move the border. The share is kept.
/// In a narrow window the chat sits above the board instead, so neither is cut off.
struct BoardSplit<Chat: View>: View {
    @ObservedObject var nav: Navigation
    let item: BoardItem
    @ViewBuilder let chat: () -> Chat
    /// The board's size when the drag began, and its size now: kept here during the drag and handed to `nav` once
    /// at the end, so only this split lays out again while the pointer moves.
    @State private var dragStart: CGFloat?
    @State private var live: CGFloat?
    @State private var hovered = false
    /// The narrowest the chat may get with its top line whole (ChatMinWidth): the border stops there.
    @State private var chatMin = BoardLayout.minChat
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        GeometryReader { geometry in
            let stacked = geometry.size.width < BoardLayout.minBoard + chatMin + 9
            let total = stacked ? geometry.size.height : geometry.size.width
            let board = live.map { Self.clamp($0, total: total, stacked: stacked, chat: chatMin) } ?? Self.clamp(total * nav.boardShare, total: total, stacked: stacked, chat: chatMin)
            let layout = stacked ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: 0))
            layout {
                chat().frame(width: stacked ? nil : max(0, total - board - 9), height: stacked ? max(0, total - board - 9) : nil)
                handle(total: total, board: board, stacked: stacked)
                // The board follows the border live, frame by frame; it keeps its zoom meanwhile (boardResizing).
                WhiteboardView(item: item) { withAnimation(BoardMotion.animation(.easeInOut(duration: 0.25), still: still)) { nav.board = nil } }
                    .frame(width: stacked ? nil : board, height: stacked ? board : nil)
                    .background(Desk.dialog)
                    .clipped()
                    .environment(\.boardResizing, dragStart != nil)
                    .transition(still ? .opacity : .move(edge: stacked ? .bottom : .trailing).combined(with: .opacity))
            }
            // The border follows the pointer directly, without an animation catching up behind it.
            .transaction { if dragStart != nil { $0.animation = nil; $0.disablesAnimations = true } }
            .onPreferenceChange(ChatMinWidth.self) { width in
                let next = max(BoardLayout.minChat, width)
                if abs(next - chatMin) > 0.5 { chatMin = next }
            }
        }
    }

    static func clamp(_ size: CGFloat, total: CGFloat, stacked: Bool = false, chat minChat: CGFloat = BoardLayout.minChat) -> CGFloat {
        let (board, chat) = stacked ? (BoardLayout.minBoardHeight, BoardLayout.minChatHeight) : (BoardLayout.minBoard, minChat)
        return min(max(size, board), max(board, total - chat - 9))
    }

    private func handle(total: CGFloat, board: CGFloat, stacked: Bool) -> some View {
        ZStack {
            Rectangle().fill(Desk.rule).frame(width: stacked ? nil : 1, height: stacked ? 1 : nil)
            Capsule().fill(hovered || dragStart != nil ? Desk.accent : Desk.edge).frame(width: stacked ? 44 : 4, height: stacked ? 4 : 44)
        }
        .frame(width: stacked ? nil : 9, height: stacked ? 9 : nil)
        .frame(maxWidth: stacked ? .infinity : nil, maxHeight: stacked ? nil : .infinity)
        .background(Desk.canvas)
        .contentShape(Rectangle())
        .onHover { inside in
            hovered = inside
            if inside { (stacked ? NSCursor.resizeUpDown : NSCursor.resizeLeftRight).push() } else { NSCursor.pop() }
        }
        // Measured in the window, not on the border itself: the border moves with the pointer, and a distance measured
        // on something that moves with it made the drag fight itself and flicker.
        .gesture(DragGesture(minimumDistance: 1, coordinateSpace: .global)
            .onChanged { value in
                let start = dragStart ?? board
                if dragStart == nil { dragStart = board }
                let moved = stacked ? value.translation.height : value.translation.width
                live = Self.clamp(start - moved, total: total, stacked: stacked, chat: chatMin)
            }
            .onEnded { _ in
                if let live { nav.boardShare = live / max(total, 1) }
                live = nil
                dragStart = nil
            })
        .animation(BoardMotion.animation(.easeOut(duration: 0.12), still: still), value: hovered)
        .help(t("Drag to make the chat or the whiteboard larger", "Ziehen, um Chat oder Whiteboard größer zu machen"))
        .accessibilityLabel(t("Border between chat and whiteboard", "Grenze zwischen Chat und Whiteboard"))
    }
}

// MARK: - Watcher proposal

/// A watcher the coordinator proposed: one sentence, how often, and Start or No. Nothing runs before "Start".
struct WatcherCard: View {
    let proposal: WatcherProposal
    @EnvironmentObject private var manager: SessionManager
    @State private var minutes: Int

    init(proposal: WatcherProposal) {
        self.proposal = proposal
        _minutes = State(initialValue: proposal.minutes)
    }

    var body: some View {
        let watch = Routine.Watch(condition: proposal.condition, minutes: minutes, cooldown: 6, night: true)
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "eye.fill").font(.system(size: 14, weight: .semibold)).foregroundStyle(Desk.accent)
                    .frame(width: 36, height: 36).background(Desk.accent.opacity(0.14), in: Circle())
                VStack(alignment: .leading, spacing: 4) {
                    Text(t("Proposed watcher", "Vorschlag: Beobachter")).font(.system(size: 12, weight: .semibold)).foregroundStyle(Desk.faint)
                    Text(proposal.sentence).font(.system(size: 15, weight: .semibold)).foregroundStyle(Desk.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            // What really runs, as stored: the summary sentence alone could say something else.
            VStack(alignment: .leading, spacing: 8) {
                detail(t("Checks", "Prüft"), proposal.condition)
                if !proposal.task.isEmpty { detail(t("Then", "Dann"), proposal.task) }
            }
            .padding(10).frame(maxWidth: .infinity, alignment: .leading)
            .background(Desk.canvas.opacity(0.55), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            HStack(spacing: 8) {
                Menu {
                    ForEach(Routine.Watch.choices, id: \.self) { choice in
                        Button(Routine.Watch(condition: "", minutes: choice).rhythm) { minutes = choice }
                    }
                } label: {
                    Label(watch.rhythm, systemImage: "clock").font(.system(size: 12.5, weight: .medium))
                }
                .menuStyle(.button).buttonStyle(.pill).fixedSize()
                if proposal.web {
                    Label(t("uses the web", "nutzt das Internet"), systemImage: "globe").font(.system(size: 12)).foregroundStyle(Desk.dim)
                }
                Label(t("quiet at night", "nachts still"), systemImage: "moon.zzz").font(.system(size: 12)).foregroundStyle(Desk.dim)
            }
            if watch.heavy {
                Label(t("Checks \(watch.checksPerDay) times a day; that uses your plan noticeably.",
                        "Prüft \(watch.checksPerDay)-mal am Tag; das verbraucht spürbar von deinem Abo."), systemImage: "gauge.with.dots.needle.67percent")
                    .font(.system(size: 12)).foregroundStyle(Desk.warning)
            }
            HStack(spacing: 8) {
                Text(t("It reports only when this happens, once, then rests for 6 hours.",
                       "Er meldet sich nur, wenn das eintritt, einmal, und ruht dann 6 Stunden."))
                    .font(.system(size: 11.5)).foregroundStyle(Desk.faint).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Button(t("No", "Nein")) { withAnimation(.easeOut(duration: 0.2)) { manager.declineWatcher(proposal.id) } }.buttonStyle(.pill)
                Button(t("Start", "Starten")) { withAnimation(.easeOut(duration: 0.2)) { _ = manager.startWatcher(proposal.id, minutes: minutes) } }
                    .buttonStyle(.primaryPill)
            }
        }
        .padding(18).frame(maxWidth: 560, alignment: .leading)
        .background(Desk.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Desk.accent.opacity(0.3)) }
        .rise(0, distance: 10)
    }

    private func detail(_ label: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label.uppercased()).font(.system(size: 10, weight: .semibold)).foregroundStyle(Desk.faint)
            Text(text).font(.system(size: 12.5)).foregroundStyle(Desk.text).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Setting proposal

/// A change of a setting the coordinator suggested: what changes, worded by the app, the coordinator's reason, and
/// Apply or No. Nothing changes before "Apply".
struct SettingCard: View {
    let proposal: SettingProposal
    @EnvironmentObject private var manager: SessionManager

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "slider.horizontal.3").font(.system(size: 14, weight: .semibold)).foregroundStyle(Desk.accent)
                    .frame(width: 36, height: 36).background(Desk.accent.opacity(0.14), in: Circle())
                VStack(alignment: .leading, spacing: 4) {
                    Text(t("Suggested change", "Vorschlag: Einstellung ändern")).font(.system(size: 12, weight: .semibold)).foregroundStyle(Desk.faint)
                    Text(proposal.change).font(.system(size: 15, weight: .semibold)).foregroundStyle(Desk.text).fixedSize(horizontal: false, vertical: true)
                    if !proposal.reason.isEmpty {
                        Text(proposal.reason).font(.system(size: 13)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                    }
                    if proposal.key == .instructions {
                        // Permanent instructions are read whole before they change: the new text in full, the old one
                        // a click away.
                        ScrollView {
                            Text(proposal.after).font(.system(size: 12)).foregroundStyle(Desk.text).textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .frame(maxHeight: 240).fixedSize(horizontal: false, vertical: true)
                        .padding(10).background(Desk.canvas.opacity(0.55), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        DisclosureGroup(t("Previous text", "Bisheriger Text")) {
                            Text(proposal.before.isEmpty ? "–" : proposal.before).font(.system(size: 12)).foregroundStyle(Desk.dim)
                                .textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 4)
                        }
                        .font(.system(size: 12)).foregroundStyle(Desk.dim)
                    }
                }
            }
            HStack(spacing: 8) {
                Text(t("You can change it back at any time.", "Du kannst es jederzeit zurückstellen.")).font(.system(size: 11.5)).foregroundStyle(Desk.faint)
                Spacer(minLength: 8)
                Button(t("No", "Nein")) { withAnimation(.easeOut(duration: 0.2)) { manager.declineSetting(proposal.id) } }.buttonStyle(.pill)
                Button(t("Apply", "Übernehmen")) { withAnimation(.easeOut(duration: 0.2)) { _ = manager.applySetting(proposal.id) } }.buttonStyle(.primaryPill)
            }
        }
        .padding(18).frame(maxWidth: 560, alignment: .leading)
        .background(Desk.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Desk.accent.opacity(0.3)) }
        .rise(0, distance: 10)
    }
}
