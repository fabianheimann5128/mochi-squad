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

    init(item: BoardItem, close: @escaping () -> Void) {
        self.item = item
        self.close = close
        _model = StateObject(wrappedValue: BoardModel(file: item.file))
    }

    /// The squad the board belongs to: the folder above "Whiteboards".
    private var project: URL { item.file.deletingLastPathComponent().deletingLastPathComponent() }
    private var coordinator: Agent? { agents.agents(in: project).first(where: \.isCoordinator) }

    var body: some View {
        VStack(spacing: 0) {
            header
            Rectangle().fill(Desk.rule).frame(height: 1)
            BoardCanvas(model: model, artist: coordinator?.name ?? "Mochi", avatar: coordinator?.avatar)
        }
        .background(Desk.canvas)
        // Written only inside the registered squad the board lies in (the folder above "Whiteboards" until then).
        .onAppear { if let squad = WhiteboardMode.squad(of: item.file, in: settings.projects) { model.root = squad } }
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
                        let title = BoardDoc.read(file)?.title ?? file.lastPathComponent
                        if file == item.file { Label(title, systemImage: "checkmark") } else { Text(title) }
                    }
                }
                if !boards.isEmpty { Divider() }
                Button { WhiteboardMode.open(in: project, nav: nav, fresh: true) } label: { Label(t("New board", "Neue Tafel"), systemImage: "plus") }
            } label: {
                HStack(spacing: 5) {
                    Text(model.doc.title?.isEmpty == false ? model.doc.title! : "Whiteboard")
                        .font(.system(size: 13.5, weight: .semibold)).foregroundStyle(Desk.text).lineLimit(1).truncationMode(.tail)
                    Image(systemName: "chevron.down").font(.system(size: 9.5, weight: .semibold)).foregroundStyle(Desk.dim)
                }.contentShape(Rectangle())
            }
            // A long title gives way (shortened) before the buttons do.
            .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize(horizontal: false, vertical: true).layoutPriority(-1)
            .help(t("Switch board or start a new one", "Tafel wechseln oder neu anfangen"))
            Spacer(minLength: 4)
            tool("plus.rectangle.on.rectangle", t("New board", "Neue Tafel")) { WhiteboardMode.open(in: project, nav: nav, fresh: true) }
            tool("folder", t("Show in Finder", "Im Finder zeigen")) { NSWorkspace.shared.activateFileViewerSelecting([item.file]) }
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

    /// A board the coordinator opened: beside a chat of its own squad, never beside another squad's chat. The window
    /// first switches to that squad (which closes any board of the old one), then the board follows.
    static func show(_ request: BoardRequest, nav: Navigation, settle: TimeInterval = 0.35) {
        guard nav.project != request.project else { show(request.file, nav: nav); return }
        nav.project = request.project
        DispatchQueue.main.asyncAfter(deadline: .now() + settle) {
            MainActor.assumeIsolated {
                // The user went elsewhere meanwhile: the board stays closed rather than beside a foreign chat.
                guard nav.project == request.project else { return }
                show(request.file, nav: nav)
            }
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
