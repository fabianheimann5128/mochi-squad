import SwiftUI

/// Whiteboard mode: a board beside the chat, with its name, the squad's other boards and a new one.
struct BoardScreen: View {
    let item: BoardItem
    let close: () -> Void
    @StateObject private var model: BoardModel
    @EnvironmentObject private var nav: Navigation
    @EnvironmentObject private var agents: AgentStore
    @EnvironmentObject private var settings: SettingsStore
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var deleting = false
    @State private var deleteFailed = false

    init(item: BoardItem, close: @escaping () -> Void) {
        self.item = item
        self.close = close
        _model = StateObject(wrappedValue: BoardModel(file: item.file))
    }

    /// The squad the board belongs to: the registered one it lies in (else the folder above "Whiteboards").
    private var project: URL {
        WhiteboardMode.squad(of: item.file, in: settings.projects) ?? item.file.deletingLastPathComponent().deletingLastPathComponent()
    }
    private var coordinator: Agent? { agents.agents(in: project).first(where: \.isCoordinator) }

    var body: some View {
        VStack(spacing: 0) {
            header
            Rectangle().fill(Desk.rule).frame(height: 1)
            BoardCanvas(model: model, artist: coordinator?.name ?? "Mochi", avatar: coordinator?.avatar)
        }
        .background(Desk.canvas)
        // Written only inside the registered squad the board lies in (the folder above "Whiteboards" until then).
        .onAppear {
            if let squad = WhiteboardMode.squad(of: item.file, in: settings.projects) { model.root = squad }
            // What the coordinator's open_whiteboard waits for before it calls the board open.
            nav.shownBoard = item.file
        }
        .onDisappear { if nav.shownBoard == item.file { nav.shownBoard = nil } }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "rectangle.3.group").font(.system(size: 14, weight: .medium)).foregroundStyle(Desk.accent)
                .frame(width: 30, height: 30).background(Desk.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 9))
            Menu {
                let boards = BoardDoc.all(in: project)
                ForEach(boards.prefix(15), id: \.self) { file in
                    Button {
                        withAnimation(BoardMotion.animation(.easeInOut(duration: 0.25), still: still)) { nav.board = BoardItem(file: file) }
                    } label: {
                        let title = BoardDoc.read(file, root: project)?.title ?? file.lastPathComponent
                        if file == item.file { Label(title, systemImage: "checkmark") } else { Text(title) }
                    }
                }
                if !boards.isEmpty { Divider() }
                Button { WhiteboardMode.open(in: project, nav: nav, fresh: true) } label: { Label(t("New whiteboard", "Neues Whiteboard"), systemImage: "plus") }
                Button(role: .destructive) { deleting = true } label: { Label(t("Delete this whiteboard …", "Dieses Whiteboard löschen …"), systemImage: "trash") }
            } label: {
                HStack(spacing: 5) {
                    Text(model.doc.title?.isEmpty == false ? model.doc.title! : "Whiteboard")
                        .font(.system(size: 13.5, weight: .semibold)).foregroundStyle(Desk.text).lineLimit(1).truncationMode(.tail)
                    Image(systemName: "chevron.down").font(.system(size: 9.5, weight: .semibold)).foregroundStyle(Desk.dim)
                }.contentShape(Rectangle())
            }
            // A long title gives way (shortened) before the buttons do.
            .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize(horizontal: false, vertical: true).layoutPriority(-1)
            .confirmationDialog(t("Delete “\(boardTitle)”?", "„\(boardTitle)“ löschen?"), isPresented: $deleting) {
                Button(t("Move to Trash", "In den Papierkorb"), role: .destructive) { deleteBoard() }
                Button(t("Cancel", "Abbrechen"), role: .cancel) {}
            } message: {
                Text(t("The whiteboard goes to the Trash; you can put it back from there.", "Das Whiteboard kommt in den Papierkorb; von dort kannst du es zurückholen."))
            }
            .alert(t("The whiteboard could not be deleted.", "Das Whiteboard ließ sich nicht löschen."), isPresented: $deleteFailed) { Button("OK") {} }
            .help(t("Switch whiteboard or start a new one", "Whiteboard wechseln oder neu anfangen"))
            Spacer(minLength: 4)
            tool("plus.rectangle.on.rectangle", t("New whiteboard", "Neues Whiteboard")) { WhiteboardMode.open(in: project, nav: nav, fresh: true) }
            tool("folder", t("Show in Finder", "Im Finder zeigen")) { NSWorkspace.shared.activateFileViewerSelecting([item.file]) }
            tool("xmark", t("Close the whiteboard", "Whiteboard schließen"), action: close)
        }
        .padding(.horizontal, 14).frame(height: 54)
    }

    private var boardTitle: String { model.doc.title?.isEmpty == false ? model.doc.title! : "Whiteboard" }

    /// To the Trash (never deleted for good), then on to the squad's next board, or closed when none is left.
    private func deleteBoard() {
        let file = item.file
        guard Attachments.inside(file, project), (try? FileManager.default.trashItem(at: file, resultingItemURL: nil)) != nil else {
            deleteFailed = true; return
        }
        if let next = BoardDoc.all(in: project).first(where: { $0 != file }) {
            withAnimation(BoardMotion.animation(.easeInOut(duration: 0.25), still: still)) { nav.board = BoardItem(file: next) }
        } else {
            close()
        }
    }

    private func tool(_ symbol: String, _ help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 13, weight: .medium)).foregroundStyle(Desk.dim)
                .frame(width: 28, height: 28).contentShape(Rectangle())
        }
        .buttonStyle(.press).help(help).accessibilityLabel(help)
    }
}

/// Opening and closing whiteboard mode: the chat list folds away, the coordinator slides into the rail, chat and
/// board share the window half and half (the border can be dragged).
@MainActor enum WhiteboardMode {
    static func isOpen(_ nav: Navigation) -> Bool { nav.board?.kind == .board }

    /// The board open beside a chat of this squad, if any.
    static func board(_ nav: Navigation, in project: URL) -> URL? {
        guard let item = nav.board, item.kind == .board, Attachments.inside(item.file, project) else { return nil }
        return item.file
    }

    /// The squad's latest board, or a new one (`fresh`, or when it has none yet).
    static func open(in project: URL, nav: Navigation, fresh: Bool = false, title: String? = nil) {
        let file = (fresh ? nil : BoardDoc.all(in: project).first)
            ?? (try? BoardDoc.create(in: project, title: title ?? t("Whiteboard", "Whiteboard")))
        guard let file else { return }
        show(file, nav: nav)
    }

    static func show(_ file: URL, nav: Navigation) {
        withAnimation(BoardMotion.animation(.spring(response: 0.5, dampingFraction: 0.86), still: BoardMotion.reduced)) {
            if nav.board == nil { nav.boardShare = 0.5 }
            nav.board = BoardItem(file: file)
        }
    }

    /// A board the coordinator opened: squad, its chat (the coordinator's, when known) and board change together, so
    /// the board never sits beside another squad's chat. Whether it really shows is checked afterwards (`BoardOutcome`).
    static func show(_ request: BoardRequest, nav: Navigation, chat: UUID?) {
        withAnimation(BoardMotion.animation(.spring(response: 0.5, dampingFraction: 0.86), still: BoardMotion.reduced)) {
            if nav.project != request.project {
                nav.project = request.project
                nav.selection = chat.map { .agent($0) }
            } else if let chat, nav.selection == nil { nav.selection = .agent(chat) }
            if nav.board == nil { nav.boardShare = 0.5 }
            nav.board = BoardItem(file: request.file)
        }
    }

    /// The registered squad a file lies in (by its path as given, links not followed).
    static func squad(of file: URL, in projects: [URL]) -> URL? {
        let path = file.standardizedFileURL.path
        return projects.filter { path.hasPrefix($0.standardizedFileURL.path + "/") }.max { $0.path.count < $1.path.count }
    }

    static func toggle(in project: URL, nav: Navigation) {
        if isOpen(nav) {
            withAnimation(BoardMotion.animation(.spring(response: 0.45, dampingFraction: 0.9), still: BoardMotion.reduced)) { nav.board = nil }
        } else { open(in: project, nav: nav) }
    }

    /// What the user sends from a chat: when they ask for the board, it opens first; while it is open, the message
    /// names it for the agent.
    static func prepare(_ text: String, project: URL, nav: Navigation) -> String { text + cue(for: text, project: project, nav: nav) }

    /// The board line alone ("" without a board).
    static func cue(for text: String, project: URL, nav: Navigation) -> String {
        if BoardCue.wantsBoard(text), board(nav, in: project) == nil { open(in: project, nav: nav, fresh: true) }
        guard let file = board(nav, in: project) else { return "" }
        return BoardCue.line(for: file, project: project)
    }
}

/// A board the coordinator opened, with the squad it belongs to.
struct BoardRequest: Equatable {
    let file: URL
    let project: URL
    /// Matches the window's report to the tool call that waits for it.
    var id = UUID()
}

/// What the window really showed after the coordinator opened a board. The tool says exactly that to the agent, so it
/// never tells the user "it is open beside the chat" while another squad, nothing or a hidden window is showing.
enum BoardOutcome: Equatable {
    /// Beside the chat of its squad, the window visible and the app in front.
    case shown
    /// Shown so, but the app is in the background.
    case background
    /// Set beside the chat, but the window is minimised or the app hidden.
    case hidden
    /// The window shows another squad (the user went elsewhere meanwhile).
    case otherSquad
    /// The squad is showing, but not the board beside its chat.
    case notShown
    /// No window answered in time (closed, or busy).
    case noWindow

    /// `chatSquad`: the squad of the chat on screen; `shown`: the board file on screen.
    static func of(_ request: BoardRequest, project: URL?, chatSquad: URL?, shown: URL?, visible: Bool, active: Bool) -> BoardOutcome {
        func same(_ a: URL?, _ b: URL) -> Bool { a?.standardizedFileURL.path == b.standardizedFileURL.path }
        guard same(project, request.project) else { return .otherSquad }
        guard same(shown, request.file), same(chatSquad, request.project) else { return .notShown }
        guard visible else { return .hidden }
        return active ? .shown : .background
    }

    /// The tool's answer. Texts are read by agents: English.
    func answer(file: URL, project: URL) -> [String: Any] {
        let squad = "\"\(project.lastPathComponent)\""
        let draw = "Draw on it: write the whole board as JSON into this file (format: section \"Whiteboard\" in \(BoardCue.guide.path)). "
            + "Read it again before every change and keep the ids; the user may move or edit cards. Keep your chat answer short."
        let (status, note): (String, String) = switch self {
        case .shown: ("open", "The board is open beside the chat of squad \(squad) on the user's Mac. " + draw)
        case .background: ("open-in-background", "The board is beside the chat of squad \(squad), but the app is in the background: "
            + "the user sees it when they switch to Mochi Squad. Say so. " + draw)
        case .hidden: ("not-visible", "The board was created and set beside the chat of squad \(squad), but the app's window is "
            + "minimised or hidden, so the user does not see it now. Say so. " + draw)
        case .otherSquad: ("not-shown", "The board was created in squad \(squad), but the window is showing another squad, so it is "
            + "not on screen. Tell the user it is in that squad (display button in its chat). " + draw)
        case .notShown: ("not-shown", "The board was created in squad \(squad), but the window did not show it beside that squad's chat. "
            + "Tell the user they can open it with the display button in that chat. " + draw)
        case .noWindow: ("not-shown", "The board was created in squad \(squad), but no window of the app confirmed showing it "
            + "(the window may be closed). Tell the user it is there. " + draw)
        }
        return ["file": file.path, "project": project.path, "status": status, "opened": self == .shown || self == .background, "note": note]
    }
}

/// The header button with the little screen: opens and closes whiteboard mode.
struct WhiteboardButton: View {
    let project: URL
    @EnvironmentObject private var nav: Navigation
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        let open = WhiteboardMode.board(nav, in: project) != nil
        Button { WhiteboardMode.toggle(in: project, nav: nav) } label: {
            Image(systemName: open ? "display.2" : "display").font(.system(size: 14)).foregroundStyle(open ? Desk.accent : Desk.dim)
                .frame(width: 36, height: 36).background(open ? AnyShapeStyle(Desk.accent.opacity(0.16)) : AnyShapeStyle(Desk.glass), in: Circle())
                .overlay { Circle().strokeBorder(open ? Desk.accent.opacity(0.45) : Desk.glassStroke) }.contentShape(Circle())
        }
        .buttonStyle(.press)
        .help(open ? t("Close the whiteboard", "Whiteboard schließen")
                   : t("Whiteboard: the agent draws along while you talk", "Whiteboard: der Agent zeichnet mit, während ihr redet"))
        .accessibilityLabel("Whiteboard")
        .animation(BoardMotion.animation(.spring(response: 0.3, dampingFraction: 0.75), still: still), value: open)
    }
}
