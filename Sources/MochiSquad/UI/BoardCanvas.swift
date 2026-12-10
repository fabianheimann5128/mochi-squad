import AppKit
import Charts
import SwiftUI
import UniformTypeIdentifiers

// MARK: - The board's file, live

/// One whiteboard file: read again the moment the agent writes it (checked several times a second), and written when
/// the user moves, edits or adds a card. Every change glides into place. Writing happens off the main thread, merged
/// card by card with what the agent wrote meanwhile; a file that never was a readable board is never written over.
@MainActor final class BoardModel: ObservableObject {
    let file: URL
    /// The squad the file must stay in: nothing is read or written through a link out of it.
    var root: URL
    @Published private(set) var doc = BoardDoc()
    @Published private(set) var plan = BoardPlan()
    /// Branch colours of a mind map, so a branch reads as one.
    @Published private(set) var tints = [String: String]()
    @Published private(set) var missing = false
    /// The file is there but is not a board right now (the agent is mid-write, or wrote something else).
    @Published private(set) var unreadable = false
    /// Why the file cannot be read (too large, not a board, outside the squad).
    @Published private(set) var failure: BoardDoc.Failure?
    /// Why the user's last change is not in the file: the board shows it, marked as not saved.
    @Published private(set) var unsaved: String?
    /// When the agent last changed the board: the "drawing" sign shows for a few seconds.
    @Published private(set) var drawnAt: Date?
    /// When the user's change and the agent's touched the same field (the user's was kept).
    @Published private(set) var clashedAt: Date?
    /// Reduce motion: changes appear without gliding.
    var still = false
    /// A readable board was shown: only then can the user change it.
    @Published private(set) var editable = false
    /// The file's version the shown board is based on; the user's changes are what differs from it.
    private var origin = BoardDoc()
    /// Counts every change of `doc`: a plan made off the main thread lands only if the board did not change meanwhile.
    private var revision = 0
    private var pending = 0
    private var stamp: String?
    private var loop: Task<Void, Never>?
    /// One line for all boards: writes happen in order, never on the main thread.
    static let writer = DispatchQueue(label: "MochiSquad.board-writer", qos: .userInitiated)
    /// Where the whole arrangement of a dropped card's board is worked out, off the main thread.
    static let planner = DispatchQueue(label: "MochiSquad.board-planner", qos: .userInitiated)

    init(file: URL, root: URL? = nil) {
        self.file = file
        self.root = root ?? file.deletingLastPathComponent().deletingLastPathComponent()
        stamp = Self.stamp(file)
        missing = stamp == nil
        switch load() {
        case .success(let doc): origin = doc; editable = true; set(doc, animated: false)
        case .failure(.missing): break
        case .failure(let why): unreadable = true; failure = why
        }
    }

    /// Through the squad's folder, link by link refused (BoardDoc.Folder).
    private func load() -> Result<BoardDoc, BoardDoc.Failure> { BoardDoc.load(file, root: root) }

    func start() {
        guard loop == nil else { return }
        loop = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(350))
                self?.poll()
            }
        }
    }

    func stop() { loop?.cancel(); loop = nil }

    func poll() {
        // While a change is on its way to the file, the file is the app's own.
        guard pending == 0 else { return }
        let now = Self.stamp(file)
        guard now != stamp else { return }
        stamp = now
        missing = now == nil
        guard now != nil else { return }
        switch load() {
        case .success(let disk):
            unreadable = false; failure = nil
            // Changes that could not be saved stay on top of what the agent wrote.
            let next = editable && doc != origin ? BoardDoc.merge(base: origin, mine: doc, theirs: disk).doc : disk
            origin = disk
            editable = true
            if next != doc { drawnAt = Date(); set(next, animated: true) }
        case .failure(let why):
            unreadable = true; failure = why
        }
    }

    private func set(_ doc: BoardDoc, animated: Bool) {
        revision += 1
        let apply = {
            self.doc = doc
            self.plan = BoardPlan.make(doc)
            self.tints = Self.branchTints(doc, plan: self.plan)
        }
        if animated && !still { withAnimation(.spring(response: 0.6, dampingFraction: 0.82), apply) } else { apply() }
    }

    /// The user's change: drawn at once, then written for the agent to read.
    func change(_ edit: (inout BoardDoc) -> Void) {
        guard editable else { return }
        var next = doc
        edit(&next)
        next.clean()
        guard next != doc else { return }
        remember(from: doc, to: next)
        set(next, animated: true)
        save()
    }

    // MARK: Undo

    /// The user's own changes, to take back (⌘Z) and bring again (⇧⌘Z). What the agent draws is not on the list. Each
    /// entry holds only what the user's step touched (BoardDoc.Step); taking it back puts those cards, links and groups
    /// as they were onto the board as it is now, so a card the agent drew meanwhile is not lost.
    @Published private(set) var undoable = [BoardDoc.Step]()
    @Published private(set) var redoable = [BoardDoc.Step]()

    /// The window's own list, so Edit ▸ Undo and ⌘Z take back a board step instead of the last typing elsewhere.
    weak var undoManager: UndoManager?

    private func remember(from old: BoardDoc, to new: BoardDoc) {
        let step = BoardDoc.Step(from: old, to: new)
        guard !step.isEmpty else { return }
        undoable.append(step)
        if undoable.count > 100 { undoable.removeFirst() }
        redoable = []
        register(redo: false)
    }

    /// Tells the window's list about the step, so the menu offers it; the board keeps the steps themselves.
    private func register(redo: Bool) {
        guard let undoManager else { return }
        undoManager.registerUndo(withTarget: self) { model in
            if redo { model.redo() } else { model.undo() }
        }
        undoManager.setActionName(t("Whiteboard change", "Whiteboard-Änderung"))
    }

    func undo() {
        guard editable, let step = undoable.popLast() else { return }
        redoable.append(step)
        apply(step, undo: true)
        // Registered while undoing, it lands on the window's redo list.
        register(redo: true)
    }

    func redo() {
        guard editable, let step = redoable.popLast() else { return }
        undoable.append(step)
        apply(step, undo: false)
        register(redo: false)
    }

    private func apply(_ step: BoardDoc.Step, undo: Bool) {
        var next = doc
        next.apply(step, undo: undo)
        next.clean()
        guard next != doc else { return }
        set(next, animated: true)
        save()
    }

    /// Several cards moved together (a selection of more than one), by the same distance.
    func move(_ ids: Set<String>, by offset: CGSize) {
        guard editable, offset != .zero else { return }
        change { doc in
            for i in doc.nodes.indices where ids.contains(doc.nodes[i].id) {
                let frame = plan.frames[doc.nodes[i].id] ?? .zero
                doc.nodes[i].x = ((frame.minX + offset.width) * 10).rounded() / 10
                doc.nodes[i].y = ((frame.minY + offset.height) * 10).rounded() / 10
            }
        }
    }

    /// Copies of cards with the connections between them: the copies' ids, to select them. Without an offset the copies
    /// stand right beside the originals, a small gap apart, so neither hides the other.
    @discardableResult
    func duplicate(_ ids: Set<String>, offset given: CGFloat? = nil) -> Set<String> {
        guard editable, !ids.isEmpty else { return [] }
        var made = [String: String]()
        let all = ids.compactMap { plan.frames[$0] }.reduce(CGRect.null) { $0.union($1) }
        let shift = given.map { CGSize(width: $0, height: $0) } ?? CGSize(width: all.isNull ? 28 : all.width + 24, height: 0)
        change { doc in
            for node in doc.nodes where ids.contains(node.id) {
                var copy = node
                copy.id = freeID(node.id.split(separator: "-").first.map(String.init) ?? "card", taken: Set(doc.nodes.map(\.id)).union(made.values))
                let frame = plan.frames[node.id] ?? .zero
                copy.x = Double(frame.minX + shift.width); copy.y = Double(frame.minY + shift.height)
                copy.parent = node.parent.flatMap { ids.contains($0) ? nil : $0 }
                made[node.id] = copy.id
                doc.nodes.append(copy)
            }
            for edge in doc.edges ?? [] where ids.contains(edge.from) && ids.contains(edge.to) {
                if let from = made[edge.from], let to = made[edge.to] { doc.edges?.append(.init(from: from, to: to, label: edge.label, dashed: edge.dashed)) }
            }
        }
        return Set(made.values)
    }

    /// A card resized by its corner: its own width and height from now on.
    func resize(_ id: String, to size: CGSize) {
        change { doc in
            guard let i = doc.nodes.firstIndex(where: { $0.id == id }) else { return }
            let frame = plan.frames[id] ?? .zero
            doc.nodes[i].x = Double(frame.minX); doc.nodes[i].y = Double(frame.minY)
            doc.nodes[i].w = (Double(size.width)).rounded()
            doc.nodes[i].h = (Double(size.height)).rounded()
        }
    }

    /// A card without its own size again: the size its text calls for.
    func naturalSize(_ id: String) {
        change { doc in
            guard let i = doc.nodes.firstIndex(where: { $0.id == id }) else { return }
            doc.nodes[i].w = nil; doc.nodes[i].h = nil
        }
    }

    /// A card dropped by the user: on the main thread only that card moves (its frame and its group's), so letting
    /// go stays quick on a full board. The whole arrangement follows from the planner queue and lands only if nothing
    /// changed meanwhile; the file is written on the writer queue, merged with what the agent wrote.
    func move(_ id: String, to place: CGPoint) {
        guard editable, let index = doc.nodes.firstIndex(where: { $0.id == id }) else { return }
        // Within the bounds `clean()` keeps, to a tenth of a point.
        func bounded(_ value: CGFloat) -> Double { min(max((Double(value) * 10).rounded() / 10, -100_000), 100_000) }
        let x = bounded(place.x), y = bounded(place.y)
        guard doc.nodes[index].x != x || doc.nodes[index].y != y else { return }
        var next = doc
        next.nodes[index].x = x
        next.nodes[index].y = y
        remember(from: doc, to: next)
        var quick = plan
        let size = quick.frames[id]?.size ?? BoardPlan.size(of: next.nodes[index])
        quick.frames[id] = CGRect(x: x, y: y, width: size.width, height: size.height)
        if let group = next.nodes[index].group, quick.groups[group] != nil, next.arrangement != .columns {
            let members = next.nodes.filter { $0.group == group }.compactMap { quick.frames[$0.id] }
            if let first = members.first {
                let box = members.dropFirst().reduce(first) { $0.union($1) }
                quick.groups[group] = CGRect(x: box.minX - 24, y: box.minY - 50, width: box.width + 48, height: box.height + 74)
            }
        }
        revision += 1
        doc = next
        plan = quick
        replan()
        save()
    }

    /// The whole arrangement of what the board shows now, worked out off the main thread.
    private func replan() {
        let doc = doc, revision = revision
        Self.planner.async {
            let plan = BoardPlan.make(doc), tints = Self.branchTints(doc, plan: plan)
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    // A newer change brings its own plan.
                    guard self.revision == revision, plan != self.plan || tints != self.tints else { return }
                    let apply = { self.plan = plan; self.tints = tints }
                    if self.still { apply() } else { withAnimation(.spring(response: 0.6, dampingFraction: 0.82), apply) }
                }
            }
        }
    }

    /// Writes what the board shows (again, after a failure).
    func save() {
        let base = origin, mine = doc, file = file, root = root, chain = chain
        pending += 1
        Self.writer.async {
            // While earlier writes are on their way, `origin` is older than the file: what the last write sent is the
            // base, so a step taken back quickly (⌘Z right after a change) is not merged away as "unchanged".
            let result = Result { try BoardDoc.save(base: chain.base ?? base, mine: mine, to: file, root: root) }
            if case .success = result { chain.base = mine }
            DispatchQueue.main.async { MainActor.assumeIsolated { self.saved(result) } }
        }
    }

    /// What the last successful write sent; read and written on the writer queue only.
    private final class Chain: @unchecked Sendable { var base: BoardDoc? }
    private let chain = Chain()

    private func saved(_ result: Result<(doc: BoardDoc, clashes: Int), Error>) {
        pending -= 1
        if pending == 0 {
            // Nothing is on its way any more: the next write is based on `origin` again.
            let chain = chain
            Self.writer.async { chain.base = nil }
        }
        stamp = Self.stamp(file)
        missing = stamp == nil
        switch result {
        case .success(let written):
            unsaved = nil; unreadable = false; failure = nil
            if written.clashes > 0 { clashedAt = Date() }
            // Later changes are still on their way; the last one brings the board up to date.
            guard pending == 0 else { return }
            origin = written.doc
            // What the agent wrote meanwhile, merged in: its arrangement too is worked out off the main thread.
            if written.doc != doc { revision += 1; doc = written.doc; replan() }
        case .failure(let error):
            unsaved = error.localizedDescription
        }
    }

    /// Waits until every change made so far has been written (or failed).
    func settle() async {
        await withCheckedContinuation { done in Self.planner.async { DispatchQueue.main.async { done.resume() } } }
        await withCheckedContinuation { done in Self.writer.async { DispatchQueue.main.async { done.resume() } } }
    }

    /// The board as shown, into a file the user picked (when it cannot go back into its own).
    func saveCopy(to target: URL) throws { try doc.encoded().write(to: target, options: .atomic) }

    func report(_ error: Error) { unsaved = error.localizedDescription }

    func freeID(_ base: String, taken extra: Set<String> = []) -> String {
        let taken = Set(doc.nodes.map(\.id)).union(extra)
        var counter = doc.nodes.count + extra.count + 1
        while taken.contains("\(base)\(counter)") { counter += 1 }
        return "\(base)\(counter)"
    }

    static func stamp(_ file: URL) -> String? {
        guard let values = try? file.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey]) else { return nil }
        return "\(values.contentModificationDate?.timeIntervalSince1970 ?? 0)-\(values.fileSize ?? 0)"
    }

    /// Mind map: each first branch gets a colour of its own, which its twigs keep unless they name one.
    nonisolated static func branchTints(_ doc: BoardDoc, plan: BoardPlan) -> [String: String] {
        guard doc.arrangement == .mindmap else { return [:] }
        let palette = ["blue", "orange", "teal", "pink", "purple", "green", "yellow", "red"]
        var tint = [String: String]()
        var parentOf = [String: String]()
        for edge in plan.implied { parentOf[edge.to] = edge.from }
        let root = doc.nodes.first { parentOf[$0.id] == nil }?.id
        var index = 0
        for edge in plan.implied where edge.from == root {
            tint[edge.to] = doc.nodes.first { $0.id == edge.to }?.color ?? palette[index % palette.count]
            index += 1
        }
        for node in doc.nodes where tint[node.id] == nil {
            var walk = node.id, steps = 0
            while let up = parentOf[walk], tint[up] == nil, steps < 50 { walk = up; steps += 1 }
            if let up = parentOf[walk], let colour = tint[up] { tint[node.id] = node.color ?? colour }
        }
        return tint
    }
}

// MARK: - Colours

enum BoardColor {
    static func named(_ name: String?) -> Color? {
        guard let name = name?.lowercased().trimmingCharacters(in: .whitespaces), !name.isEmpty else { return nil }
        switch name {
        case "yellow", "gelb": return Color(red: 0.98, green: 0.84, blue: 0.36)
        case "orange": return Color(red: 0.98, green: 0.62, blue: 0.32)
        case "red", "rot": return Color(red: 0.95, green: 0.42, blue: 0.42)
        case "pink", "rosa": return Color(red: 0.96, green: 0.52, blue: 0.75)
        case "purple", "lila", "violet": return Color(red: 0.68, green: 0.56, blue: 0.98)
        case "blue", "blau": return Color(red: 0.42, green: 0.62, blue: 0.98)
        case "teal", "türkis", "cyan": return Color(red: 0.32, green: 0.80, blue: 0.78)
        case "green", "grün": return Color(red: 0.45, green: 0.82, blue: 0.52)
        case "gray", "grey", "grau": return Color(white: 0.62)
        default:
            let hex = name.hasPrefix("#") ? String(name.dropFirst()) : name
            guard hex.count == 6, let value = Int(hex, radix: 16) else { return nil }
            return Color(red: Double((value >> 16) & 255) / 255, green: Double((value >> 8) & 255) / 255, blue: Double(value & 255) / 255)
        }
    }

    static let choices = ["yellow", "orange", "red", "pink", "purple", "blue", "teal", "green", "gray"]

    static func title(_ name: String) -> String {
        switch name {
        case "yellow": return t("Yellow", "Gelb")
        case "orange": return "Orange"
        case "red": return t("Red", "Rot")
        case "pink": return t("Pink", "Rosa")
        case "purple": return t("Purple", "Lila")
        case "blue": return t("Blue", "Blau")
        case "teal": return t("Teal", "Türkis")
        case "green": return t("Green", "Grün")
        default: return t("Gray", "Grau")
        }
    }
}

// MARK: - Motion

/// Reduce motion: the board's own movements happen without gliding.
enum BoardMotion {
    @MainActor static var reduced: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }
    static func animation(_ animation: Animation, still: Bool) -> Animation? { still ? nil : animation }
}

// MARK: - Camera

/// Zoom and position of the board. Two fingers move it, a pinch (or ⌘ with the wheel) zooms around the pointer.
@MainActor final class BoardCamera: ObservableObject {
    @Published var scale: CGFloat = 1
    @Published var pan: CGSize = .zero
    /// The user moved or zoomed by hand: the board stops fitting itself to what is drawn.
    var moved = false
    var hovering = false
    var pointer: CGPoint = .zero
    var size: CGSize = .zero
    private var monitor: Any?

    static let range: ClosedRange<CGFloat> = 0.15...2.5
    /// "Show everything" may go below the usual floor for a very large board; zooming out by hand may then follow.
    private(set) var floor = range.lowerBound

    func attach() {
        guard monitor == nil else { return }
        // Pinching is the board's own MagnifyGesture (BoardCanvas); here only the scroll wheel and two-finger scrolling.
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.scrollWheel]) { [weak self] event in
            // Only plain values cross into the main actor, never the event itself; each read only where it is valid.
            guard event.type == .scrollWheel else { return event }
            let command = event.modifierFlags.contains(.command)
            let precise = event.hasPreciseScrollingDeltas, dx = event.scrollingDeltaX, dy = event.scrollingDeltaY
            let used = MainActor.assumeIsolated { () -> Bool in
                guard let self, self.hovering else { return false }
                switch event.type {
                case .scrollWheel:
                    if command || !precise {
                        self.zoom(by: 1 + dy * (precise ? 0.012 : 0.1), at: self.pointer)
                    } else {
                        self.pan.width += dx
                        self.pan.height += dy
                    }
                default: return false
                }
                self.moved = true
                return true
            }
            return used ? nil : event
        }
    }

    func detach() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }

    func zoom(by factor: CGFloat, at point: CGPoint) {
        let next = min(max(scale * factor, min(floor, scale)), Self.range.upperBound)
        guard next != scale else { return }
        pan = CGSize(width: point.x - (point.x - pan.width) * next / scale, height: point.y - (point.y - pan.height) * next / scale)
        scale = next
    }

    /// Everything drawn in view, not larger than life, however large the board.
    func fit(_ rect: CGRect, animated: Bool) {
        guard size.width > 40, size.height > 40 else { return }
        let target = rect.insetBy(dx: -70, dy: -70)
        let next = max(min(size.width / target.width, (size.height - 70) / target.height, 1.15), 0.001)
        floor = min(Self.range.lowerBound, next)
        let apply = {
            self.scale = next
            self.pan = CGSize(width: self.size.width / 2 - next * target.midX, height: (self.size.height - 60) / 2 - next * target.midY)
        }
        if animated && !BoardMotion.reduced { withAnimation(.spring(response: 0.7, dampingFraction: 0.86), apply) } else { apply() }
    }

    /// Brings a card into view (chosen with the keyboard), moving no more than needed.
    func reveal(_ rect: CGRect) {
        let shown = CGRect(x: rect.minX * scale + pan.width, y: rect.minY * scale + pan.height, width: rect.width * scale, height: rect.height * scale)
        let room = CGRect(origin: .zero, size: size).insetBy(dx: 30, dy: 60)
        guard !room.contains(shown), room.width > 0, room.height > 0 else { return }
        moved = true
        pan.width += shown.minX < room.minX ? room.minX - shown.minX : shown.maxX > room.maxX ? room.maxX - shown.maxX : 0
        pan.height += shown.minY < room.minY ? room.minY - shown.minY : shown.maxY > room.maxY ? room.maxY - shown.maxY : 0
    }

    /// A point on screen as a point on the board.
    func board(_ point: CGPoint) -> CGPoint { CGPoint(x: (point.x - pan.width) / scale, y: (point.y - pan.height) / scale) }
}

// MARK: - The board

struct BoardCanvas: View {
    @ObservedObject var model: BoardModel
    /// Who draws: shown on an empty board.
    var artist: String = "Mochi"
    var avatar: String?
    @StateObject private var camera = BoardCamera()
    @State private var selected: String?
    @State private var editing: String?
    @State private var draft = ""
    @State private var drag: (id: String, by: CGSize)?
    @State private var panStart: CGSize?
    /// More cards chosen besides `selected` (with the frame or ⇧-click): moved, coloured, copied and deleted together.
    @State private var group = Set<String>()
    /// A card being resized by its corner, with the size it has under the pointer.
    @State private var resizing: (id: String, size: CGSize)?
    /// A connection being drawn from a card's edge point, to where the pointer is (board coordinates).
    @State private var linking: (from: String, to: CGPoint)?
    /// The frame drawn with ⇧ and the pointer on the empty board (screen coordinates).
    @State private var marquee: (start: CGPoint, end: CGPoint)?
    /// Lines that show a dragged card is aligned with another one.
    @State private var guides = [BoardGuide]()
    /// Cards copied with ⌘C, pasted with ⌘V.
    @State private var clipboard = Set<String>()
    @State private var hovered: String?
    @FocusState private var focused: Bool
    @FocusState private var fieldFocused: Bool
    /// Why the last picture could not be saved.
    @State private var exportProblem: String?
    @Environment(\.accessibilityReduceMotion) private var still
    @Environment(\.undoManager) private var undoManager
    @Environment(\.boardResizing) private var splitDragging
    /// The pinch so far, to zoom by each step's change only.
    @State private var pinch: CGFloat?
    /// The one fit after the room stopped changing.
    @State private var refit: Task<Void, Never>?

    /// Every chosen card.
    private var chosen: Set<String> { var all = group; if let selected { all.insert(selected) }; return all }

    var body: some View {
        GeometryReader { area in
            ZStack(alignment: .topLeading) {
                DotGrid(scale: camera.scale, pan: camera.pan)
                    .contentShape(Rectangle())
                    .gesture(panning)
                    .gesture(SpatialTapGesture(count: 2).onEnded { tap in addSticky(at: camera.board(tap.location)) })
                    .simultaneousGesture(TapGesture().onEnded { finishEditing(); selected = nil; focused = true })
                content
                    .scaleEffect(camera.scale, anchor: .topLeading)
                    .offset(x: camera.pan.width + model.plan.bounds.minX * camera.scale,
                            y: camera.pan.height + model.plan.bounds.minY * camera.scale)
                // The frame being drawn around cards.
                if let marquee {
                    let rect = CGRect(x: min(marquee.start.x, marquee.end.x), y: min(marquee.start.y, marquee.end.y),
                                      width: abs(marquee.end.x - marquee.start.x), height: abs(marquee.end.y - marquee.start.y))
                    RoundedRectangle(cornerRadius: 4).fill(Desk.accent.opacity(0.08))
                        .overlay { RoundedRectangle(cornerRadius: 4).strokeBorder(Desk.accent.opacity(0.7), lineWidth: 1) }
                        .frame(width: rect.width, height: rect.height).offset(x: rect.minX, y: rect.minY)
                        .allowsHitTesting(false)
                }
                // The tools for what is chosen, floating above it.
                if model.editable, editing == nil, drag == nil, resizing == nil, linking == nil, let box = chosenBox {
                    // Clear of the card and of its dots on top. Worked out apart: some compilers time out on it inline.
                    let barX: CGFloat = min(max(box.midX, 190), area.size.width - 190)
                    let barY: CGFloat = max(box.minY - 44, 70)
                    selectionBar
                        .fixedSize()
                        .position(x: barX, y: barY)
                        .transition(still ? .opacity : .opacity.combined(with: .scale(scale: 0.96)))
                }
                if model.doc.nodes.isEmpty {
                    Group { if model.editable || model.missing { self.empty } else { self.broken } }.frame(width: area.size.width, height: area.size.height)
                }
                // A file that never was a board shows its own explanation, without tools.
                let broken = !model.editable && !model.missing && model.doc.nodes.isEmpty
                VStack {
                    HStack { if !broken { status }; Spacer() }.padding(14)
                    Spacer()
                    if !broken { toolbar.padding(.bottom, 16) }
                }.frame(width: area.size.width, height: area.size.height)
            }
            .frame(width: area.size.width, height: area.size.height, alignment: .topLeading)
            .clipped()
            .background(Desk.canvas)
            // Two fingers on the trackpad: zoom around the point between them, step by step, without an animation.
            .simultaneousGesture(MagnifyGesture(minimumScaleDelta: 0.005)
                .onChanged { value in
                    let last = pinch ?? 1
                    pinch = value.magnification
                    guard last > 0 else { return }
                    let anchor = CGPoint(x: value.startAnchor.x * area.size.width, y: value.startAnchor.y * area.size.height)
                    var quiet = Transaction(); quiet.disablesAnimations = true
                    withTransaction(quiet) { camera.zoom(by: value.magnification / last, at: anchor) }
                    camera.moved = true
                }
                .onEnded { _ in pinch = nil })
            .onContinuousHover { phase in
                switch phase {
                case .active(let point): camera.hovering = true; camera.pointer = point
                case .ended: camera.hovering = false
                }
            }
            .onAppear {
                model.still = still
                camera.size = area.size
                camera.fit(model.plan.bounds, animated: false)
                camera.attach()
                model.start()
            }
            .onDisappear { camera.detach(); model.stop() }
            .onChange(of: still) { _, now in model.still = now }
            .onChange(of: area.size) { old, size in
                camera.size = size
                // While the room changes (the border dragged, the chat list folding in or out): same zoom, the middle
                // stays the middle. Fitting anew for every frame made the board shrink and grow and stutter; it fits
                // once the size has rested for a moment.
                camera.pan.width += (size.width - old.width) / 2
                camera.pan.height += (size.height - old.height) / 2
                refit?.cancel()
                guard !splitDragging, !camera.moved else { return }
                refit = Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(220))
                    guard !Task.isCancelled, !camera.moved else { return }
                    camera.fit(model.plan.bounds, animated: !still)
                }
            }
            // Let go: the board fits its new room once, gliding.
            .onChange(of: splitDragging) { _, now in if !now, !camera.moved { camera.fit(model.plan.bounds, animated: !still) } }
            // While the agent draws, the view follows what it adds, unless the user took the camera.
            .onChange(of: model.plan.bounds) { _, bounds in if !camera.moved { camera.fit(bounds, animated: !still) } }
        }
        .focusable()
        .focused($focused)
        .focusEffectDisabled()
        .onAppear { model.undoManager = undoManager }
        .onChange(of: undoManager) { _, manager in model.undoManager = manager }
        .onDisappear { undoManager?.removeAllActions(withTarget: model) }
        .onKeyPress(keys: [.delete, .deleteForward]) { _ in
            guard editing == nil, !chosen.isEmpty else { return .ignored }
            removeChosen()
            return .handled
        }
        .onKeyPress(.escape) {
            if editing != nil { editing = nil; return .handled }
            if !chosen.isEmpty { selected = nil; group = []; return .handled }
            return .ignored
        }
        // ⌘Z, ⇧⌘Z, ⌘D, ⌘A, ⌘C, ⌘V: the usual commands, on the board itself.
        .onKeyPress(phases: .down) { press in
            guard editing == nil, press.modifiers.contains(.command) else { return .ignored }
            switch press.characters.lowercased() {
            case "z": if press.modifiers.contains(.shift) { model.redo() } else { model.undo() }; group = []; return .handled
            case "d": choose(model.duplicate(chosen)); return .handled
            case "a": choose(Set(model.doc.nodes.map(\.id))); return .handled
            case "c": guard !chosen.isEmpty else { return .ignored }; clipboard = chosen; return .handled
            case "v": guard !clipboard.isEmpty else { return .ignored }; choose(model.duplicate(clipboard.filter { id in model.doc.nodes.contains { $0.id == id } }, offset: 40)); return .handled
            default: return .ignored
            }
        }
        // Without a pointer: arrows choose a card, ⇧ with an arrow connects the chosen card to the next, ↩ edits it.
        .onKeyPress(keys: [.upArrow, .downArrow, .leftArrow, .rightArrow]) { press in
            guard editing == nil, let direction = BoardPlan.Direction(press.key) else { return .ignored }
            choose(toward: direction, connect: press.modifiers.contains(.shift))
            return .handled
        }
        .onKeyPress(.return) {
            guard editing == nil, let id = selected, let node = model.doc.nodes.first(where: { $0.id == id }) else { return .ignored }
            startEditing(node)
            return .handled
        }
    }

    private func choose(toward direction: BoardPlan.Direction, connect: Bool) {
        guard let next = model.plan.neighbour(of: selected, toward: direction) else { return }
        if connect, let from = selected { link(from, to: next) }
        selected = next
        if let frame = model.plan.frames[next] { camera.reveal(frame) }
    }

    private func link(_ from: String, to id: String) {
        guard model.editable, from != id else { return }
        model.change { doc in
            var edges = doc.edges ?? []
            if !edges.contains(where: { $0.from == from && $0.to == id }) { edges.append(.init(from: from, to: id)) }
            doc.edges = edges
        }
    }

    // MARK: Drawing

    private var content: some View {
        let bounds = model.plan.bounds
        let frames = liveFrames
        let shift = CGSize(width: -bounds.minX, height: -bounds.minY)
        func moved(_ rect: CGRect) -> CGRect { rect.offsetBy(dx: shift.width, dy: shift.height) }
        return ZStack(alignment: .topLeading) {
            ForEach(Array(model.plan.rings.enumerated()), id: \.offset) { _, radius in
                // Each ring a faint disc: together they shade towards the middle.
                Circle().fill(Color(white: 0.96).opacity(0.025))
                    .overlay { Circle().strokeBorder(Color(white: 0.96).opacity(0.12), style: StrokeStyle(lineWidth: 1.5, dash: [6, 7])) }
                    .frame(width: radius * 2, height: radius * 2)
                    .position(x: shift.width, y: shift.height)
                    .allowsHitTesting(false)
            }
            ForEach(model.doc.groups ?? []) { group in
                if let frame = model.plan.groups[group.id] {
                    GroupFrame(group: group, columns: model.doc.arrangement == .columns)
                        .frame(width: frame.width, height: frame.height)
                        .position(x: moved(frame).midX, y: moved(frame).midY)
                }
            }
            ForEach(model.plan.implied) { edge in
                if let from = frames[edge.from], let to = frames[edge.to] {
                    EdgeShape(from: moved(from), to: moved(to), arrow: model.doc.arrangement == .steps, curved: true,
                              fromRound: round(edge.from), toRound: round(edge.to))
                        .stroke(tint(edge.to).opacity(0.55), style: StrokeStyle(lineWidth: model.doc.arrangement == .mindmap ? 2.5 : 2, lineCap: .round))
                        .allowsHitTesting(false)
                }
            }
            ForEach(model.doc.edges ?? []) { edge in
                if let from = frames[edge.from], let to = frames[edge.to] {
                    EdgeShape(from: moved(from), to: moved(to), arrow: true, curved: true, fromRound: round(edge.from), toRound: round(edge.to))
                        .stroke(Color(white: 0.85).opacity(0.6), style: StrokeStyle(lineWidth: 1.8, lineCap: .round, dash: edge.dashed == true ? [6, 5] : []))
                        .allowsHitTesting(false)
                    if let label = edge.label, !label.isEmpty {
                        let middle = CGPoint(x: (moved(from).midX + moved(to).midX) / 2, y: (moved(from).midY + moved(to).midY) / 2)
                        Text(label).font(.system(size: 12, weight: .medium)).foregroundStyle(Desk.text).lineLimit(2)
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(Desk.canvas.opacity(0.92), in: Capsule()).overlay { Capsule().strokeBorder(Desk.edge) }
                            .frame(maxWidth: 180).position(middle)
                    }
                }
            }
            ForEach(model.doc.nodes) { node in
                if let frame = frames[node.id] {
                    card(node, frame: frame)
                        .position(x: moved(frame).midX, y: moved(frame).midY)
                        .transition(still ? .opacity : .scale(scale: 0.6).combined(with: .opacity))
                }
            }
            // Alignment lines while dragging.
            ForEach(guides, id: \.self) { guide in
                Path { path in
                    if guide.vertical {
                        path.move(to: CGPoint(x: guide.at + shift.width, y: guide.from + shift.height))
                        path.addLine(to: CGPoint(x: guide.at + shift.width, y: guide.to + shift.height))
                    } else {
                        path.move(to: CGPoint(x: guide.from + shift.width, y: guide.at + shift.height))
                        path.addLine(to: CGPoint(x: guide.to + shift.width, y: guide.at + shift.height))
                    }
                }
                .stroke(Color(red: 1, green: 0.35, blue: 0.55), style: StrokeStyle(lineWidth: 1 / max(camera.scale, 0.1), dash: [4 / max(camera.scale, 0.1), 3 / max(camera.scale, 0.1)]))
                .allowsHitTesting(false)
            }
            // A connection being drawn: from the card's edge to the pointer.
            if let linking, let from = frames[linking.from] {
                let target = card(at: linking.to, except: linking.from).flatMap { frames[$0] }
                EdgeShape(from: moved(from), to: target.map(moved) ?? CGRect(x: linking.to.x + shift.width, y: linking.to.y + shift.height, width: 0, height: 0),
                          arrow: true, curved: true, fromRound: round(linking.from))
                    .stroke(Desk.accent, style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: target == nil ? [6, 5] : []))
                    .allowsHitTesting(false)
            }
            // The handles of the card under the pointer or the one chosen: four dots to connect, a corner to resize.
            if model.editable, editing == nil, drag == nil, let id = handleCard, let frame = frames[id] {
                // Above every card (a chosen card is lifted itself), so its own dots and corner can be grabbed.
                handles(id, frame: moved(frame)).zIndex(10)
            }
        }
        .coordinateSpace(name: "board")
        .frame(width: max(bounds.width, 1), height: max(bounds.height, 1), alignment: .topLeading)
    }

    /// Frames with the card being dragged where the pointer is.
    private var liveFrames: [String: CGRect] {
        var frames = model.plan.frames
        if let drag {
            // A chosen group moves as one; otherwise only the dragged card.
            let moving = chosen.count > 1 && chosen.contains(drag.id) ? chosen : [drag.id]
            for id in moving { if let frame = frames[id] { frames[id] = frame.offsetBy(dx: drag.by.width, dy: drag.by.height) } }
        }
        if let resizing, let frame = frames[resizing.id] { frames[resizing.id] = CGRect(origin: frame.origin, size: resizing.size) }
        return frames
    }

    /// Which card shows its handles: the one being linked or resized, else the single chosen one, else the one hovered.
    private var handleCard: String? {
        if let linking { return linking.from }
        if let resizing { return resizing.id }
        if chosen.count == 1, let selected { return selected }
        return chosen.isEmpty ? hovered : nil
    }

    @ViewBuilder private func handles(_ id: String, frame: CGRect) -> some View {
        let unit = 1 / max(camera.scale, 0.1)
        let shift = CGSize(width: -model.plan.bounds.minX, height: -model.plan.bounds.minY)
        let points = [CGPoint(x: frame.midX, y: frame.minY), CGPoint(x: frame.maxX, y: frame.midY),
                      CGPoint(x: frame.midX, y: frame.maxY), CGPoint(x: frame.minX, y: frame.midY)]
        ForEach(Array(points.enumerated()), id: \.offset) { _, point in
            Circle().fill(Desk.canvas).frame(width: 12 * unit, height: 12 * unit)
                .overlay { Circle().strokeBorder(Desk.accent, lineWidth: 2 * unit) }
                .frame(width: 26 * unit, height: 26 * unit).contentShape(Circle())
                .gesture(DragGesture(minimumDistance: 2, coordinateSpace: .named("board"))
                    .onChanged { value in
                        camera.moved = true
                        linking = (id, CGPoint(x: value.location.x - shift.width, y: value.location.y - shift.height))
                    }
                    .onEnded { value in
                        let point = CGPoint(x: value.location.x - shift.width, y: value.location.y - shift.height)
                        if let target = card(at: point, except: id) { link(id, to: target); selected = target; group = [] }
                        linking = nil
                    })
                .help(t("Drag to another card to connect", "Auf eine andere Karte ziehen, um zu verbinden"))
                .position(point)
                .accessibilityHidden(true)
        }
        if chosen.contains(id) || resizing?.id == id {
            // The corner to make the card larger or smaller.
            let knob = CGPoint(x: frame.maxX, y: frame.maxY)
            RoundedRectangle(cornerRadius: 3 * unit).fill(Desk.accent).frame(width: 11 * unit, height: 11 * unit)
                .overlay { RoundedRectangle(cornerRadius: 3 * unit).strokeBorder(Desk.canvas, lineWidth: 1.5 * unit) }
                .frame(width: 24 * unit, height: 24 * unit).contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 1, coordinateSpace: .named("board"))
                    .onChanged { value in
                        camera.moved = true
                        guard let start = model.plan.frames[id] else { return }
                        let width = max(80, start.width + value.translation.width), height = max(44, start.height + value.translation.height)
                        let round = model.doc.nodes.first { $0.id == id }?.kind == .circle
                        resizing = (id, round ? CGSize(width: max(width, height), height: max(width, height)) : CGSize(width: width, height: height))
                    }
                    .onEnded { _ in
                        if let resizing { model.resize(resizing.id, to: resizing.size) }
                        resizing = nil
                    })
                .onHover { inside in if inside { NSCursor.resizeLeftRight.push() } else { NSCursor.pop() } }
                .help(t("Drag to resize", "Ziehen, um die Größe zu ändern"))
                .position(knob)
                .accessibilityHidden(true)
        }
    }

    /// The chosen cards' outline on screen, for the floating tools.
    private var chosenBox: CGRect? {
        let frames = chosen.compactMap { model.plan.frames[$0] }
        guard let first = frames.first else { return nil }
        let box = frames.dropFirst().reduce(first) { $0.union($1) }
        return CGRect(x: camera.pan.width + box.minX * camera.scale, y: camera.pan.height + box.minY * camera.scale,
                      width: box.width * camera.scale, height: box.height * camera.scale)
    }

    /// Above the chosen cards: colour, shape, copy and delete, one click each.
    private var selectionBar: some View {
        let ids = chosen
        let single = ids.count == 1 ? model.doc.nodes.first { $0.id == ids.first } : nil
        return HStack(spacing: 6) {
            ForEach(["yellow", "orange", "pink", "purple", "blue", "teal", "green", "gray"], id: \.self) { colour in
                let current = ids.allSatisfy { id in model.doc.nodes.first { $0.id == id }?.color == colour }
                Button { recolour(ids, colour) } label: {
                    Circle().fill(BoardColor.named(colour) ?? .gray).frame(width: 16, height: 16)
                        .overlay { Circle().strokeBorder(Color.white.opacity(current ? 0.95 : 0.15), lineWidth: current ? 2 : 1) }
                        .padding(3).contentShape(Circle())
                }
                .buttonStyle(.press).help(BoardColor.title(colour)).accessibilityLabel(BoardColor.title(colour))
            }
            Rectangle().fill(Color.white.opacity(0.12)).frame(width: 1, height: 18).padding(.horizontal, 2)
            if let single {
                Menu {
                    ForEach([("box", t("Box", "Kasten"), "rectangle"), ("sticky", t("Sticky note", "Zettel"), "note"),
                             ("circle", t("Circle", "Kreis"), "circle"), ("diamond", t("Decision", "Entscheidung"), "diamond"),
                             ("pill", t("Label", "Etikett"), "capsule")], id: \.0) { shape in
                        Button { model.change { doc in if let i = doc.nodes.firstIndex(where: { $0.id == single.id }) { doc.nodes[i].shape = shape.0 } } } label: {
                            Label(shape.1, systemImage: shape.2)
                        }
                    }
                } label: { barIcon(BoardCard.symbol(single.kind)) }
                .menuStyle(.button).buttonStyle(.press).menuIndicator(.hidden).fixedSize()
                .help(t("Shape", "Form")).accessibilityLabel(t("Shape", "Form"))
                Button { startEditing(single) } label: { barIcon("character.cursor.ibeam") }
                    .buttonStyle(.press).help(t("Edit text (↩)", "Text bearbeiten (↩)")).accessibilityLabel(t("Edit text", "Text bearbeiten"))
            }
            Button { let copies = model.duplicate(ids); choose(copies) } label: { barIcon("plus.square.on.square") }
                .buttonStyle(.press).help(t("Duplicate (⌘D)", "Duplizieren (⌘D)")).accessibilityLabel(t("Duplicate", "Duplizieren"))
            Button { removeChosen() } label: { barIcon("trash", tint: Desk.danger) }
                .buttonStyle(.press).help(t("Delete (⌫)", "Löschen (⌫)")).accessibilityLabel(t("Delete", "Löschen"))
        }
        .padding(.horizontal, 8).frame(height: 40)
        .background(.ultraThinMaterial, in: Capsule())
        .background(Desk.dialog.opacity(0.7), in: Capsule())
        .overlay { Capsule().strokeBorder(Color.white.opacity(0.12)) }
        .shadow(color: .black.opacity(0.4), radius: 14, y: 6)
        .environment(\.colorScheme, .dark)
    }

    private func barIcon(_ name: String, tint: Color = Desk.text) -> some View {
        Image(systemName: name).font(.system(size: 13, weight: .medium)).foregroundStyle(tint)
            .frame(width: 30, height: 30).contentShape(Rectangle())
    }

    private func recolour(_ ids: Set<String>, _ colour: String) {
        model.change { doc in for i in doc.nodes.indices where ids.contains(doc.nodes[i].id) { doc.nodes[i].color = colour } }
    }

    /// Makes these cards the chosen ones.
    private func choose(_ ids: Set<String>) {
        if !ids.isEmpty { camera.moved = true }
        selected = ids.sorted().first
        group = ids.subtracting(selected.map { [$0] } ?? [])
    }

    private func removeChosen() {
        let ids = chosen
        guard !ids.isEmpty else { return }
        camera.moved = true
        selected = nil
        group = []
        model.change { doc in
            doc.nodes.removeAll { ids.contains($0.id) }
            doc.edges?.removeAll { ids.contains($0.from) || ids.contains($0.to) }
            for i in doc.nodes.indices where doc.nodes[i].parent.map(ids.contains) == true { doc.nodes[i].parent = nil }
        }
    }

    /// While a card is dragged: if one of its edges or its middle comes within a few points of another card's, it
    /// snaps there and a fine line shows the alignment.
    private func snapped(_ id: String, by raw: CGSize) -> (by: CGSize, guides: [BoardGuide]) {
        guard let frame = model.plan.frames[id] else { return (raw, []) }
        let moving = frame.offsetBy(dx: raw.width, dy: raw.height)
        let others = model.plan.frames.filter { !chosen.contains($0.key) && $0.key != id }.map(\.value)
        let reach = 6 / max(camera.scale, 0.1)
        var best: (dx: CGFloat, at: CGFloat, other: CGRect)?, bestY: (dy: CGFloat, at: CGFloat, other: CGRect)?
        for other in others {
            for (mine, theirs) in [(moving.minX, other.minX), (moving.midX, other.midX), (moving.maxX, other.maxX), (moving.minX, other.maxX), (moving.maxX, other.minX)] {
                let delta = theirs - mine
                if abs(delta) <= reach, abs(delta) < abs(best?.dx ?? .infinity) { best = (delta, theirs, other) }
            }
            for (mine, theirs) in [(moving.minY, other.minY), (moving.midY, other.midY), (moving.maxY, other.maxY), (moving.minY, other.maxY), (moving.maxY, other.minY)] {
                let delta = theirs - mine
                if abs(delta) <= reach, abs(delta) < abs(bestY?.dy ?? .infinity) { bestY = (delta, theirs, other) }
            }
        }
        var by = raw, lines = [BoardGuide]()
        if let best {
            by.width += best.dx
            let placed = moving.offsetBy(dx: best.dx, dy: 0)
            lines.append(BoardGuide(vertical: true, at: best.at, from: min(placed.minY, best.other.minY) - 12, to: max(placed.maxY, best.other.maxY) + 12))
        }
        if let bestY {
            by.height += bestY.dy
            let placed = moving.offsetBy(dx: 0, dy: bestY.dy)
            lines.append(BoardGuide(vertical: false, at: bestY.at, from: min(placed.minX, bestY.other.minX) - 12, to: max(placed.maxX, bestY.other.maxX) + 12))
        }
        return (by, lines)
    }

    /// The card under a point of the board, the topmost first.
    private func card(at point: CGPoint, except id: String? = nil) -> String? {
        model.doc.nodes.reversed().first { node in node.id != id && (model.plan.frames[node.id]?.insetBy(dx: -6, dy: -6).contains(point) ?? false) }?.id
    }

    private func round(_ id: String) -> Bool { model.doc.nodes.first { $0.id == id }?.kind == .circle }

    private func tint(_ id: String) -> Color {
        let node = model.doc.nodes.first { $0.id == id }
        return BoardColor.named(node?.color ?? model.tints[id]) ?? Color(white: 0.75)
    }

    private func card(_ node: BoardDoc.Node, frame: CGRect) -> some View {
        let central = node.id == (model.doc.center ?? model.doc.nodes.first?.id) && [.mindmap, .rings].contains(model.doc.arrangement)
        return BoardCard(node: node, size: frame.size, tint: BoardColor.named(node.color ?? model.tints[node.id]),
                         central: central, number: model.plan.numbers[node.id], selected: chosen.contains(node.id))
            .overlay {
                if editing == node.id {
                    // Written right on the card: its own colour and corners, the text where it stands, a caret to type.
                    let paper = node.kind == .sticky ? (BoardColor.named(node.color ?? model.tints[node.id]) ?? BoardColor.named("yellow")!) : Color(white: 0.155)
                    let corner = RoundedRectangle(cornerRadius: BoardCard.corner(node.kind, central: central), style: .continuous)
                    TextField("", text: $draft, axis: .vertical)
                        .textFieldStyle(.plain).font(.system(size: 14, weight: .semibold)).multilineTextAlignment(.center)
                        .foregroundStyle(node.kind == .sticky ? Color.black.opacity(0.85) : Desk.text)
                        .tint(node.kind == .sticky ? Color.black.opacity(0.7) : Desk.accent)
                        .padding(14).frame(width: frame.width, height: frame.height)
                        .background {
                            corner.fill(paper)
                                .overlay { if node.kind == .sticky { corner.fill(Color.white.opacity(0.18)) } }
                        }
                        .clipShape(node.kind == .circle ? AnyShape(Circle()) : AnyShape(corner))
                        .focused($fieldFocused).onSubmit(finishEditing)
                        .onAppear { fieldFocused = true }
                }
            }
            .zIndex(drag?.id == node.id ? 2 : chosen.contains(node.id) ? 1 : 0)
            .scaleEffect(drag?.id == node.id ? 1.04 : 1)
            .shadow(color: .black.opacity(drag?.id == node.id ? 0.45 : 0), radius: 18, y: 10)
            .onTapGesture(count: 2) { startEditing(node) }
            .onTapGesture { tapped(node.id) }
            // Measured on the screen (global), then turned into board units once by the zoom: the card stays under the
            // pointer at every zoom. Measured inside the zoomed board and divided again, it ran ahead of the pointer.
            .gesture(DragGesture(minimumDistance: 3, coordinateSpace: .global)
                .onChanged { value in
                    // Dragging a card that is not chosen chooses it alone; a chosen group moves as one. From now on the
                    // view stays where it is: fitting the board again after the drop made the card seem to jump away.
                    camera.moved = true
                    if !chosen.contains(node.id) { selected = node.id; group = [] }
                    let raw = CGSize(width: value.translation.width / max(camera.scale, 0.01), height: value.translation.height / max(camera.scale, 0.01))
                    if chosen.count > 1 { drag = (node.id, raw); guides = [] } else {
                        let snap = snapped(node.id, by: raw)
                        drag = (node.id, snap.by)
                        guides = snap.guides
                    }
                }
                .onEnded { _ in
                    guard let by = drag?.by else { return }
                    drag = nil
                    guides = []
                    // From where the card was before the drag: `frame` is the shown frame, already moved by the drag, and
                    // adding the drag to it once more sent the card twice as far as the pointer went.
                    let start = model.plan.frames[node.id] ?? frame
                    if chosen.count > 1, chosen.contains(node.id) { model.move(chosen, by: by) }
                    else { model.move(node.id, to: start.offsetBy(dx: by.width, dy: by.height).origin) }
                })
            .onHover { inside in if inside { hovered = node.id } else if hovered == node.id { hovered = nil } }
            .contextMenu { if model.editable { menu(for: node) } }
            .help(t("Double-click or ↩ to edit · drag a dot on its edge to another card to connect · ⇧-click chooses several · ⌫ deletes",
                    "Doppelklick oder ↩ bearbeitet · einen Punkt am Rand auf eine andere Karte ziehen verbindet · ⇧-Klick wählt mehrere · ⌫ löscht"))
            // VoiceOver: each card is one element with its own actions.
            .accessibilityElement(children: editing == node.id ? .contain : .combine)
            .accessibilityAddTraits(selected == node.id ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction { focused = true; selected = node.id }
            .accessibilityAction(named: t("Edit text", "Text bearbeiten")) { if model.editable { startEditing(node) } }
            .accessibilityAction(named: t("Connect from the chosen card", "Von der gewählten Karte verbinden")) {
                if let from = selected { link(from, to: node.id) }
                selected = node.id
            }
            .accessibilityAction(named: t("Delete", "Löschen")) { remove(node.id) }
    }

    @ViewBuilder private func menu(for node: BoardDoc.Node) -> some View {
        Button(t("Edit text", "Text bearbeiten")) { startEditing(node) }
        Menu(t("Colour", "Farbe")) {
            ForEach(BoardColor.choices, id: \.self) { colour in
                Button(BoardColor.title(colour)) { model.change { doc in if let i = doc.nodes.firstIndex(where: { $0.id == node.id }) { doc.nodes[i].color = colour } } }
            }
        }
        Menu(t("Shape", "Form")) {
            ForEach([("box", t("Box", "Kasten")), ("sticky", t("Sticky note", "Zettel")), ("circle", t("Circle", "Kreis")),
                     ("diamond", t("Decision", "Entscheidung")), ("pill", t("Label", "Etikett"))], id: \.0) { shape in
                Button(shape.1) { model.change { doc in if let i = doc.nodes.firstIndex(where: { $0.id == node.id }) { doc.nodes[i].shape = shape.0 } } }
            }
        }
        if node.x != nil {
            Button(t("Let it be arranged again", "Wieder automatisch anordnen")) {
                model.change { doc in if let i = doc.nodes.firstIndex(where: { $0.id == node.id }) { doc.nodes[i].x = nil; doc.nodes[i].y = nil } }
            }
        }
        Divider()
        Button(t("Delete", "Löschen"), role: .destructive) { remove(node.id) }
    }

    // MARK: Editing

    private func tapped(_ id: String) {
        focused = true
        finishEditing()
        // ⇧-click adds a card to the chosen ones (or takes it out again); a plain click chooses it alone.
        if NSEvent.modifierFlags.contains(.shift) {
            if chosen.contains(id) { if selected == id { selected = group.first; group.remove(group.first ?? "") } else { group.remove(id) } }
            else if selected == nil { selected = id } else { group.insert(id) }
            return
        }
        group = []
        selected = id
    }

    private func startEditing(_ node: BoardDoc.Node) {
        guard model.editable else { return }
        selected = node.id
        draft = node.text
        editing = node.id
    }

    private func finishEditing() {
        guard let id = editing else { return }
        editing = nil
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        model.change { doc in if let i = doc.nodes.firstIndex(where: { $0.id == id }) { doc.nodes[i].text = text } }
    }

    private func remove(_ id: String) {
        camera.moved = true
        selected = nil
        model.change { doc in
            doc.nodes.removeAll { $0.id == id }
            doc.edges?.removeAll { $0.from == id || $0.to == id }
            for i in doc.nodes.indices where doc.nodes[i].parent == id { doc.nodes[i].parent = nil }
        }
    }

    /// A new note where the user double-clicked (or in the middle), right away in edit mode.
    private func addSticky(at point: CGPoint? = nil, shape: String = "sticky") {
        guard model.editable else { return }
        let id = model.freeID(shape == "sticky" ? "note" : "box")
        let spot = point ?? camera.board(CGPoint(x: camera.size.width / 2, y: camera.size.height / 2 - 30))
        var node = BoardDoc.Node(id: id, text: t("New idea", "Neue Idee"), shape: shape, color: shape == "sticky" ? "yellow" : nil)
        let size = BoardPlan.size(of: node)
        node.x = (spot.x - size.width / 2).rounded()
        node.y = (spot.y - size.height / 2).rounded()
        camera.moved = true
        model.change { $0.nodes.append(node) }
        startEditing(node)
        draft = ""
    }

    // MARK: Around the board

    /// Dragging the empty board moves it; with ⇧ it draws a frame that chooses every card it touches.
    private var panning: some Gesture {
        DragGesture(minimumDistance: 2)
            .onChanged { value in
                if marquee != nil || (panStart == nil && NSEvent.modifierFlags.contains(.shift)) {
                    marquee = (value.startLocation, value.location)
                    return
                }
                let start = panStart ?? camera.pan
                if panStart == nil { panStart = camera.pan }
                camera.pan = CGSize(width: start.width + value.translation.width, height: start.height + value.translation.height)
                camera.moved = true
            }
            .onEnded { value in
                if let marquee {
                    let a = camera.board(marquee.start), b = camera.board(value.location)
                    let area = CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(b.x - a.x), height: abs(b.y - a.y))
                    choose(Set(model.plan.frames.filter { $0.value.intersects(area) }.map(\.key)))
                    self.marquee = nil
                    focused = true
                }
                panStart = nil
            }
    }

    @ViewBuilder private var status: some View {
        TimelineView(.periodic(from: .now, by: 1)) { moment in
            if let reason = model.unsaved {
                // The change is on the board but not in the file: say so, and offer another try or another place.
                VStack(alignment: .leading, spacing: 8) {
                    note("exclamationmark.triangle", t("Not saved: \(reason)", "Nicht gesichert: \(reason)"), Desk.warning)
                    HStack(spacing: 8) {
                        Button(t("Try again", "Erneut versuchen")) { model.save() }
                        Button(t("Save a copy …", "Kopie sichern …")) { saveCopy() }
                    }.controlSize(.small).padding(.leading, 4)
                }
            } else if let reason = exportProblem {
                VStack(alignment: .leading, spacing: 8) {
                    note("photo.badge.exclamationmark", t("The picture was not saved: \(reason)", "Das Bild wurde nicht gesichert: \(reason)"), Desk.warning)
                    HStack(spacing: 8) {
                        Button(t("Save elsewhere …", "Woanders sichern …")) { exportPicture(choosing: true) }
                        Button(t("Dismiss", "Schließen")) { exportProblem = nil }
                    }.controlSize(.small).padding(.leading, 4)
                }
            } else if model.unreadable {
                note("exclamationmark.triangle", model.failure?.localizedDescription ?? BoardDoc.Failure.unreadable.localizedDescription, Desk.warning)
            } else if model.missing {
                note("doc.questionmark", BoardDoc.Failure.missing.localizedDescription, Desk.warning)
            } else if let clashed = model.clashedAt, moment.date.timeIntervalSince(clashed) < 5 {
                note("arrow.triangle.merge", t("\(artist) changed the same card just now; your change was kept.",
                                               "\(artist) hat gerade dieselbe Karte geändert; deine Änderung bleibt."), Desk.accent)
            } else if let drawn = model.drawnAt, moment.date.timeIntervalSince(drawn) < 4 {
                note("pencil.tip", t("\(artist) is drawing …", "\(artist) zeichnet …"), Desk.accent)
                    .transition(still ? .opacity : .opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(BoardMotion.animation(.easeOut(duration: 0.3), still: still), value: model.drawnAt)
    }

    private func note(_ symbol: String, _ text: String, _ colour: Color) -> some View {
        Label(text, systemImage: symbol).font(.system(size: 12, weight: .medium)).foregroundStyle(colour)
            .padding(.horizontal, 11).padding(.vertical, 6).background(Desk.glass, in: Capsule()).overlay { Capsule().strokeBorder(Desk.glassStroke) }
    }

    /// A file that never was a readable board: said plainly, and never written over.
    private var broken: some View {
        VStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle").font(.system(size: 30, weight: .light)).foregroundStyle(Desk.warning)
            Text(t("This board cannot be opened", "Dieses Whiteboard lässt sich nicht öffnen")).font(.system(size: 17, weight: .semibold))
            Text((model.failure ?? .unreadable).localizedDescription + " "
                 + t("Nothing is changed or written over; the file stays as it is.", "Nichts wird geändert oder überschrieben; die Datei bleibt, wie sie ist."))
                .font(.system(size: 13)).foregroundStyle(Desk.dim).multilineTextAlignment(.center).frame(maxWidth: 320)
            Button(t("Show in Finder", "Im Finder zeigen")) { NSWorkspace.shared.activateFileViewerSelecting([model.file]) }
                .padding(.top, 4)
        }
    }

    private var empty: some View {
        VStack(spacing: 10) {
            if let avatar { FreeMochi(key: avatar, size: 84) }
            Text(t("Just talk, \(artist) draws along", "Erzähl einfach, \(artist) zeichnet mit"))
                .font(.system(size: 17, weight: .semibold)).padding(.top, 4)
            Text(t("Mind map, flow, rings, steps or dashboard: whatever fits what you say.",
                   "Mindmap, Ablauf, Ringe, Schritte oder Dashboard: was zu deinem Thema passt."))
                .font(.system(size: 13)).foregroundStyle(Desk.dim).multilineTextAlignment(.center).frame(maxWidth: 300)
            Text(t("Double-click anywhere for a sticky note of your own.", "Doppelklick irgendwo legt einen eigenen Zettel an."))
                .font(.system(size: 12)).foregroundStyle(Desk.faint).padding(.top, 4)
        }
        .allowsHitTesting(false)
    }

    /// The tools; on a narrow board the rarer ones fold into a menu, so nothing is cut off at the edges.
    private var toolbar: some View {
        ViewThatFits(in: .horizontal) {
            bar {
                tool("note.text.badge.plus", t("Add a sticky note", "Zettel hinzufügen")) { addSticky() }.disabled(!model.editable)
                tool("square.badge.plus", t("Add a box", "Kasten hinzufügen")) { addSticky(shape: "box") }.disabled(!model.editable)
                divider
                arrangements(named: true)
                divider
                tool("minus", t("Zoom out", "Verkleinern")) { zoom(1 / 1.25) }
                Text("\(Int((camera.scale * 100).rounded())) %").font(.system(size: 11.5, weight: .medium).monospacedDigit())
                    .foregroundStyle(Desk.dim).frame(width: 44)
                tool("plus", t("Zoom in", "Vergrößern")) { zoom(1.25) }
                tool("arrow.down.right.and.arrow.up.left", t("Show everything", "Alles zeigen")) { showEverything() }
                divider
                tool("square.and.arrow.down", t("Save as picture in the squad folder", "Als Bild im Squad-Ordner speichern")) { exportPicture() }
            }
            bar {
                tool("note.text.badge.plus", t("Add a sticky note", "Zettel hinzufügen")) { addSticky() }.disabled(!model.editable)
                arrangements(named: false)
                tool("arrow.down.right.and.arrow.up.left", t("Show everything", "Alles zeigen")) { showEverything() }
                Menu {
                    Button { addSticky(shape: "box") } label: { Label(t("Add a box", "Kasten hinzufügen"), systemImage: "square.badge.plus") }
                        .disabled(!model.editable)
                    Button { zoom(1.25) } label: { Label(t("Zoom in", "Vergrößern"), systemImage: "plus") }
                    Button { zoom(1 / 1.25) } label: { Label(t("Zoom out", "Verkleinern"), systemImage: "minus") }
                    Divider()
                    Button { exportPicture() } label: { Label(t("Save as picture in the squad folder", "Als Bild im Squad-Ordner speichern"), systemImage: "square.and.arrow.down") }
                } label: {
                    Image(systemName: "ellipsis").font(.system(size: 13, weight: .medium)).foregroundStyle(Desk.text)
                        .frame(width: 32, height: 30).contentShape(Rectangle())
                }
                .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
                .help(t("More", "Mehr")).accessibilityLabel(t("More", "Mehr"))
            }
        }
        .padding(.horizontal, 12)
    }

    private func bar(@ViewBuilder _ tools: () -> some View) -> some View {
        HStack(spacing: 2, content: tools)
            .padding(.horizontal, 6).frame(height: 40)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay { Capsule().strokeBorder(Desk.glassStroke) }
            .shadow(color: .black.opacity(0.35), radius: 16, y: 6)
            .fixedSize()
    }

    private func arrangements(named: Bool) -> some View {
        Menu {
            ForEach(BoardDoc.Arrangement.allCases, id: \.self) { arrangement in
                Button { arrange(arrangement) } label: {
                    Label(Self.name(arrangement), systemImage: Self.symbol(arrangement))
                }
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: Self.symbol(model.doc.arrangement)).font(.system(size: 12.5, weight: .medium))
                if named { Text(Self.name(model.doc.arrangement)).font(.system(size: 12.5, weight: .medium)) }
            }.foregroundStyle(Desk.text).padding(.horizontal, named ? 10 : 9).frame(height: 30).contentShape(Rectangle())
        }
        .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
        .disabled(!model.editable)
        .help(t("How the board is arranged", "Wie das Whiteboard angeordnet ist"))
        .accessibilityLabel(t("Arrangement: \(Self.name(model.doc.arrangement))", "Anordnung: \(Self.name(model.doc.arrangement))"))
    }

    private func showEverything() {
        camera.moved = false
        camera.fit(model.plan.bounds, animated: !still)
    }

    private var divider: some View { Rectangle().fill(Desk.rule).frame(width: 1, height: 18).padding(.horizontal, 4) }

    private func tool(_ symbol: String, _ help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 13, weight: .medium)).foregroundStyle(Desk.text)
                .frame(width: 32, height: 30).contentShape(Rectangle())
        }.buttonStyle(.press).help(help).accessibilityLabel(help)
    }

    private func zoom(_ factor: CGFloat) {
        camera.moved = true
        withAnimation(BoardMotion.animation(.spring(response: 0.35, dampingFraction: 0.85), still: still)) {
            camera.zoom(by: factor, at: CGPoint(x: camera.size.width / 2, y: camera.size.height / 2))
        }
    }

    /// Another arrangement: cards placed by hand join it again.
    private func arrange(_ arrangement: BoardDoc.Arrangement) {
        camera.moved = false
        model.change { doc in
            doc.layout = arrangement.rawValue
            if arrangement != .free { for i in doc.nodes.indices { doc.nodes[i].x = nil; doc.nodes[i].y = nil } }
            else {
                let plan = BoardPlan.make(doc)
                for i in doc.nodes.indices { if let frame = plan.frames[doc.nodes[i].id] { doc.nodes[i].x = frame.minX; doc.nodes[i].y = frame.minY } }
            }
        }
    }

    static func name(_ arrangement: BoardDoc.Arrangement) -> String {
        switch arrangement {
        case .mindmap: return "Mindmap"
        case .rings: return t("Rings", "Ringe")
        case .flow: return t("Flow", "Ablauf")
        case .steps: return t("Steps", "Schritte")
        case .columns: return t("Columns", "Spalten")
        case .dashboard: return "Dashboard"
        case .free: return t("Free", "Frei")
        }
    }

    static func symbol(_ arrangement: BoardDoc.Arrangement) -> String {
        switch arrangement {
        case .mindmap: return "point.3.connected.trianglepath.dotted"
        case .rings: return "circle.circle"
        case .flow: return "arrow.triangle.branch"
        case .steps: return "list.number"
        case .columns: return "rectangle.split.3x1"
        case .dashboard: return "square.grid.2x2"
        case .free: return "hand.draw"
        }
    }

    /// The most pixels a picture of the board gets (about 256 MB while it is made); larger boards come out smaller.
    static let maxPicturePixels: CGFloat = 64_000_000
    static let maxPictureSide: CGFloat = 16_384

    /// Sharp (2×) while that fits; otherwise as much as the limits allow.
    static func pictureScale(for size: CGSize) -> CGFloat {
        guard size.width > 0, size.height > 0 else { return 2 }
        return min(2, (maxPicturePixels / (size.width * size.height)).squareRoot(), maxPictureSide / max(size.width, size.height))
    }

    /// The whole board as a PNG beside the board's file, shown in the Finder; `choosing` asks where instead.
    private func exportPicture(choosing: Bool = false) {
        exportProblem = nil
        let bounds = model.plan.bounds
        let renderer = ImageRenderer(content: content.padding(60).background(Desk.canvas).environment(\.colorScheme, .dark))
        renderer.scale = Self.pictureScale(for: CGSize(width: bounds.width + 120, height: bounds.height + 120))
        guard let image = renderer.cgImage, let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else {
            exportProblem = t("the picture could not be made.", "das Bild ließ sich nicht erstellen.")
            return
        }
        let name = model.file.lastPathComponent.replacingOccurrences(of: BoardDoc.suffix, with: "")
        var target = Attachments.freeName(for: name + ".png", in: model.file.deletingLastPathComponent())
        if choosing {
            let panel = NSSavePanel()
            panel.nameFieldStringValue = target.lastPathComponent
            panel.allowedContentTypes = [.png]
            guard panel.runModal() == .OK, let picked = panel.url else { return }
            target = picked
        }
        do { try png.write(to: target, options: .atomic) } catch {
            exportProblem = error.localizedDescription
            return
        }
        NSWorkspace.shared.activateFileViewerSelecting([target])
    }

    /// The board as shown, when it cannot be written into its own file.
    private func saveCopy() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = model.file.lastPathComponent
        guard panel.runModal() == .OK, let target = panel.url else { return }
        do {
            try model.saveCopy(to: target)
            NSWorkspace.shared.activateFileViewerSelecting([target])
        } catch { exportProblem = nil; model.report(error) }
    }
}

// MARK: - Pieces

/// Fine dots that move and scale with the board.
private struct DotGrid: View {
    let scale: CGFloat
    let pan: CGSize

    var body: some View {
        Canvas { context, size in
            var step: CGFloat = 28 * scale
            while step < 14 { step *= 2 }
            let dot = max(1, 1.6 * min(scale, 1.2))
            let startX = pan.width.truncatingRemainder(dividingBy: step) - step
            let startY = pan.height.truncatingRemainder(dividingBy: step) - step
            var path = Path()
            var x = startX
            while x < size.width + step {
                var y = startY
                while y < size.height + step {
                    path.addEllipse(in: CGRect(x: x - dot / 2, y: y - dot / 2, width: dot, height: dot))
                    y += step
                }
                x += step
            }
            context.fill(path, with: .color(Color(white: 0.96).opacity(0.09)))
        }
    }
}

/// A line from one card to another that glides along when they move. It leaves and meets each card in the middle of
/// the side that faces the other card, at a right angle, and touches the card's own outline (a circle, a diamond, a
/// note): it never stops in the air beside a round card nor runs into the middle of a square one.
struct EdgeShape: Shape {
    var from: CGRect
    var to: CGRect
    var arrow: Bool
    var curved: Bool
    /// A round card (a circle): lines meet it on its rim, spread around it, each pointing at its other end.
    var fromRound = false
    var toRound = false

    var animatableData: AnimatablePair<AnimatablePair<CGFloat, CGFloat>, AnimatablePair<CGFloat, CGFloat>> {
        get { AnimatablePair(AnimatablePair(from.midX, from.midY), AnimatablePair(to.midX, to.midY)) }
        set {
            from = CGRect(x: newValue.first.first - from.width / 2, y: newValue.first.second - from.height / 2, width: from.width, height: from.height)
            to = CGRect(x: newValue.second.first - to.width / 2, y: newValue.second.second - to.height / 2, width: to.width, height: to.height)
        }
    }

    /// Which sides face each other: left and right when the cards lie more beside than above each other.
    static func sides(_ from: CGRect, _ to: CGRect) -> (start: CGPoint, end: CGPoint, horizontal: Bool) {
        let gapX = max(to.minX - from.maxX, from.minX - to.maxX)
        let gapY = max(to.minY - from.maxY, from.minY - to.maxY)
        let horizontal = gapX >= gapY
        if horizontal {
            let rightward = to.midX >= from.midX
            return (CGPoint(x: rightward ? from.maxX : from.minX, y: from.midY), CGPoint(x: rightward ? to.minX : to.maxX, y: to.midY), true)
        }
        let downward = to.midY >= from.midY
        return (CGPoint(x: from.midX, y: downward ? from.maxY : from.minY), CGPoint(x: to.midX, y: downward ? to.minY : to.maxY), false)
    }

    /// Kept for callers that need the point where a line towards `point` leaves a rectangle.
    static func border(_ rect: CGRect, toward point: CGPoint, gap: CGFloat) -> CGPoint {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let dx = point.x - center.x, dy = point.y - center.y
        guard dx != 0 || dy != 0 else { return center }
        let sx = dx == 0 ? .infinity : (rect.width / 2 + gap) / abs(dx)
        let sy = dy == 0 ? .infinity : (rect.height / 2 + gap) / abs(dy)
        let s = min(sx, sy)
        return CGPoint(x: center.x + dx * s, y: center.y + dy * s)
    }

    /// The point on a circle's rim that faces `point`.
    static func rim(_ rect: CGRect, toward point: CGPoint) -> CGPoint {
        let center = CGPoint(x: rect.midX, y: rect.midY), radius = min(rect.width, rect.height) / 2
        let dx = point.x - center.x, dy = point.y - center.y, length = max(0.001, hypot(dx, dy))
        return CGPoint(x: center.x + dx / length * radius, y: center.y + dy / length * radius)
    }

    func path(in _: CGRect) -> Path {
        var (start, end, horizontal) = Self.sides(from, to)
        if fromRound { start = Self.rim(from, toward: end) }
        if toRound { end = Self.rim(to, toward: start) }
        var path = Path()
        path.move(to: start)
        let direction: CGPoint
        if curved {
            // A smooth S: it leaves and arrives square to the side, like a drawn mind map.
            let reach = horizontal ? abs(end.x - start.x) * 0.5 : abs(end.y - start.y) * 0.5
            let sx: CGFloat = end.x >= start.x ? 1 : -1, sy: CGFloat = end.y >= start.y ? 1 : -1
            let c1 = horizontal ? CGPoint(x: start.x + sx * reach, y: start.y) : CGPoint(x: start.x, y: start.y + sy * reach)
            let c2 = horizontal ? CGPoint(x: end.x - sx * reach, y: end.y) : CGPoint(x: end.x, y: end.y - sy * reach)
            path.addCurve(to: end, control1: c1, control2: c2)
            direction = CGPoint(x: end.x - c2.x, y: end.y - c2.y)
        } else {
            path.addLine(to: end)
            direction = CGPoint(x: end.x - start.x, y: end.y - start.y)
        }
        if arrow {
            let length = max(0.001, hypot(direction.x, direction.y))
            let ux = direction.x / length, uy = direction.y / length
            let size: CGFloat = 9
            path.move(to: CGPoint(x: end.x - ux * size - uy * size * 0.55, y: end.y - uy * size + ux * size * 0.55))
            path.addLine(to: end)
            path.addLine(to: CGPoint(x: end.x - ux * size + uy * size * 0.55, y: end.y - uy * size - ux * size * 0.55))
        }
        return path
    }
}

private struct GroupFrame: View {
    let group: BoardDoc.Group
    let columns: Bool

    var body: some View {
        let colour = BoardColor.named(group.color) ?? Color(white: 0.7)
        RoundedRectangle(cornerRadius: 18)
            .fill(colour.opacity(columns ? 0.06 : 0.08))
            .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(colour.opacity(0.32), style: StrokeStyle(lineWidth: 1.2, dash: columns ? [] : [5, 5])) }
            .overlay(alignment: .topLeading) {
                if let title = group.title, !title.isEmpty {
                    Text(title).font(.system(size: 13, weight: .semibold)).foregroundStyle(colour).lineLimit(1)
                        .padding(.horizontal, 14).padding(.top, 12)
                }
            }
    }
}

private struct Diamond: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
        path.closeSubpath()
        return path
    }
}

/// One card, drawn by its kind.
struct BoardCard: View {
    let node: BoardDoc.Node
    let size: CGSize
    let tint: Color?
    var central = false
    var number: Int?
    var selected = false
    @Environment(\.accessibilityReduceMotion) private var still

    private var colour: Color { tint ?? Desk.accent }

    var body: some View {
        shape
            .frame(width: size.width, height: size.height)
            .overlay(alignment: .topLeading) {
                if let number {
                    Text("\(number)").font(.system(size: 12, weight: .bold).monospacedDigit()).foregroundStyle(.white)
                        .frame(width: 24, height: 24).background(colour, in: Circle())
                        .overlay { Circle().strokeBorder(Desk.canvas, lineWidth: 2) }
                        .offset(x: -9, y: -9)
                }
            }
            .overlay {
                // The selection follows the card's own outline at an even distance: round for a circle, a diamond for a
                // diamond, the card's corners plus the gap for the rest.
                if selected { selection.allowsHitTesting(false) }
            }
            .animation(BoardMotion.animation(.spring(response: 0.3, dampingFraction: 0.8), still: still), value: selected)
    }

    /// The card's corner radius, which the selection follows.
    static func corner(_ kind: BoardDoc.Shape, central: Bool) -> CGFloat {
        switch kind {
        case .sticky: return 6
        case .metric, .chart: return 16
        case .box: return central ? 18 : 14
        case .title: return 8
        default: return 14
        }
    }

    @ViewBuilder private var selection: some View {
        let gap: CGFloat = 5, line: CGFloat = 2
        switch node.kind {
        case .circle:
            Circle().strokeBorder(Desk.accent, lineWidth: line).padding(-gap)
                .shadow(color: Desk.accent.opacity(0.45), radius: 8)
        case .diamond:
            Diamond().stroke(Desk.accent, lineWidth: line).padding(-gap * 1.6)
                .shadow(color: Desk.accent.opacity(0.45), radius: 8)
        case .pill:
            Capsule().strokeBorder(Desk.accent, lineWidth: line).padding(-gap)
                .shadow(color: Desk.accent.opacity(0.45), radius: 8)
        default:
            RoundedRectangle(cornerRadius: Self.corner(node.kind, central: central) + gap, style: .continuous)
                .strokeBorder(Desk.accent, lineWidth: line).padding(-gap)
                .shadow(color: Desk.accent.opacity(0.45), radius: 8)
        }
    }

    /// Text size at which the longest word still fits on one line (no word is ever broken in the middle).
    private var textSize: CGFloat {
        let base: CGFloat = central ? 17 : 14
        let room: CGFloat = switch node.kind {
        case .circle: size.width * 0.78 - 36
        case .diamond: size.width * 0.6 - 20
        default: size.width - 32
        }
        let longest = node.text.split(whereSeparator: { $0 == " " || $0 == "\n" }).map(\.count).max() ?? 1
        return max(9, min(base, room / (CGFloat(longest) * 0.62)))
    }

    private var label: some View {
        VStack(spacing: 4) {
            Text((node.icon.map { $0 + " " } ?? "") + node.text)
                .font(.system(size: textSize, weight: central ? .bold : .semibold))
            if let detail = node.detail, !detail.isEmpty {
                Text(detail).font(.system(size: 12)).opacity(0.7)
            }
        }
        .multilineTextAlignment(.center).lineSpacing(1.5)
        .minimumScaleFactor(0.7)
    }

    @ViewBuilder private var shape: some View {
        switch node.kind {
        case .sticky:
            let paper = tint ?? BoardColor.named("yellow")!
            // A clean, straight note: paper colour with a soft light from above, a fine edge and a quiet shadow.
            let corner = RoundedRectangle(cornerRadius: Self.corner(.sticky, central: false), style: .continuous)
            label.foregroundStyle(Color.black.opacity(0.82)).padding(14)
                .frame(width: size.width, height: size.height)
                .background {
                    corner.fill(paper)
                        .overlay { corner.fill(LinearGradient(colors: [Color.white.opacity(0.16), Color.white.opacity(0.0)], startPoint: .top, endPoint: .bottom)) }
                }
                .overlay { corner.strokeBorder(Color.black.opacity(0.08), lineWidth: 1) }
                .shadow(color: .black.opacity(0.28), radius: 10, y: 4)
        case .circle:
            label.foregroundStyle(Desk.text).padding(18)
                .frame(width: size.width, height: size.height)
                .background(central ? AnyShapeStyle(LinearGradient(colors: [colour.opacity(0.95), colour.opacity(0.65)], startPoint: .top, endPoint: .bottom))
                                    : AnyShapeStyle(colour.opacity(0.18)), in: Circle())
                .overlay { Circle().strokeBorder(colour.opacity(central ? 0 : 0.6), lineWidth: 1.5) }
        case .diamond:
            label.foregroundStyle(Desk.text).padding(.horizontal, 34).padding(.vertical, 22)
                .frame(width: size.width, height: size.height)
                .background(colour.opacity(0.18), in: Diamond())
                .overlay { Diamond().stroke(colour.opacity(0.7), lineWidth: 1.5) }
        case .pill:
            // One shape for fill and edge, drawn inside the card's frame, so the ends stay clean round curves.
            let pill = RoundedRectangle(cornerRadius: size.height / 2, style: .continuous)
            label.foregroundStyle(Desk.text).padding(.horizontal, 16)
                .frame(width: size.width, height: size.height)
                .background { pill.fill(colour.opacity(0.2)) }
                .overlay { pill.inset(by: 0.6).stroke(colour.opacity(0.6), lineWidth: 1.2) }
        case .title:
            Text(node.text).font(.system(size: 28, weight: .bold)).foregroundStyle(Desk.text).lineLimit(2)
                .minimumScaleFactor(0.6).frame(width: size.width, height: size.height, alignment: .leading)
        case .metric: metric
        case .chart: chart
        case .box:
            if central {
                label.foregroundStyle(.white).padding(16)
                    .frame(width: size.width, height: size.height)
                    .background(LinearGradient(colors: [colour, colour.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing),
                                in: RoundedRectangle(cornerRadius: 18))
                    .shadow(color: colour.opacity(0.45), radius: 20)
            } else {
                label.foregroundStyle(Desk.text).padding(.horizontal, 16).padding(.vertical, 12)
                    .frame(width: size.width, height: size.height)
                    .background(Color(white: 0.155), in: RoundedRectangle(cornerRadius: 14))
                    .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(tint == nil ? Desk.edge : colour.opacity(0.55), lineWidth: 1.2) }
                    .overlay(alignment: .top) {
                        if tint != nil { Capsule().fill(colour).frame(width: 34, height: 4).padding(.top, 7) }
                    }
            }
        }
    }

    private var metric: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text((node.icon.map { $0 + " " } ?? "") + node.text).font(.system(size: 12.5, weight: .medium)).foregroundStyle(Desk.dim).lineLimit(1)
            Text(node.value ?? "–").font(.system(size: 30, weight: .bold).monospacedDigit()).foregroundStyle(Desk.text)
                .lineLimit(1).minimumScaleFactor(0.5)
            if let trend = node.trend, !trend.isEmpty {
                let down = trend.hasPrefix("-") || trend.hasPrefix("−")
                Label(trend, systemImage: down ? "arrow.down.right" : "arrow.up.right").font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(down ? Color(red: 0.95, green: 0.45, blue: 0.45) : Color(red: 0.45, green: 0.85, blue: 0.55))
            }
        }
        .padding(16).frame(width: size.width, height: size.height, alignment: .topLeading)
        .background(Color(white: 0.155), in: RoundedRectangle(cornerRadius: 16))
        .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(Desk.edge) }
        .overlay(alignment: .leading) { Capsule().fill(colour).frame(width: 4).padding(.vertical, 18) }
    }

    private var chart: some View {
        let data = node.chart ?? BoardDoc.Chart()
        // Labels made unique with invisible marks, so two bars called alike stay two bars.
        let rows = data.values.indices.map { (label: data.labels[$0] + String(repeating: "\u{200B}", count: $0), value: data.values[$0]) }
        return VStack(alignment: .leading, spacing: 8) {
            Text(node.text).font(.system(size: 13.5, weight: .semibold)).foregroundStyle(Desk.text).lineLimit(1)
            Chart(rows, id: \.label) { row in
                switch data.kind {
                case .bar:
                    BarMark(x: .value("", row.label), y: .value("", row.value))
                        .foregroundStyle(LinearGradient(colors: [colour, colour.opacity(0.6)], startPoint: .top, endPoint: .bottom))
                        .cornerRadius(5)
                case .line:
                    LineMark(x: .value("", row.label), y: .value("", row.value))
                        .foregroundStyle(colour).lineStyle(StrokeStyle(lineWidth: 2.5)).interpolationMethod(.catmullRom)
                    PointMark(x: .value("", row.label), y: .value("", row.value)).foregroundStyle(colour)
                case .area:
                    AreaMark(x: .value("", row.label), y: .value("", row.value))
                        .foregroundStyle(LinearGradient(colors: [colour.opacity(0.6), colour.opacity(0.05)], startPoint: .top, endPoint: .bottom))
                        .interpolationMethod(.catmullRom)
                case .pie:
                    SectorMark(angle: .value("", max(0, row.value)), innerRadius: .ratio(0.55), angularInset: 1.5)
                        .foregroundStyle(by: .value("", row.label)).cornerRadius(3)
                }
            }
            .chartXAxis { AxisMarks { _ in AxisValueLabel().font(.system(size: 9.5)).foregroundStyle(Desk.dim) } }
            .chartYAxis { AxisMarks(position: .leading) { _ in
                AxisGridLine().foregroundStyle(Color(white: 0.96).opacity(0.07))
                AxisValueLabel().font(.system(size: 9.5)).foregroundStyle(Desk.dim)
            } }
            .chartLegend(data.kind == .pie ? .visible : .hidden)
            if let unit = data.unit, !unit.isEmpty { Text(unit).font(.system(size: 10.5)).foregroundStyle(Desk.faint) }
        }
        .padding(16).frame(width: size.width, height: size.height, alignment: .topLeading)
        .background(Color(white: 0.155), in: RoundedRectangle(cornerRadius: 16))
        .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(Desk.edge) }
    }
}

/// A Mochi without its tile, breathing (still with reduced motion).
struct FreeMochi: View {
    let key: String
    let size: CGFloat
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 20, paused: still)) { moment in
            let time = moment.date.timeIntervalSinceReferenceDate
            let phase = time.truncatingRemainder(dividingBy: 3.6)
            MochiCanvas(look: MochiLook(key: key), breathe: still ? 0 : (1 - cos(time * 2 * .pi / 2.2)) / 2,
                        blink: still || phase >= 0.16 ? 0 : sin(phase / 0.16 * .pi), showsPlate: false)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

extension BoardPlan.Direction {
    init?(_ key: KeyEquivalent) {
        switch key {
        case .upArrow: self = .up
        case .downArrow: self = .down
        case .leftArrow: self = .left
        case .rightArrow: self = .right
        default: return nil
        }
    }
}

/// A fine line that shows a dragged card is aligned with another (board coordinates).
struct BoardGuide: Equatable, Hashable {
    let vertical: Bool
    let at: CGFloat
    let from: CGFloat
    let to: CGFloat
}

extension BoardCard {
    /// The symbol of a card's shape, for the shape button above it.
    static func symbol(_ kind: BoardDoc.Shape) -> String {
        switch kind {
        case .sticky: return "note"
        case .circle: return "circle"
        case .diamond: return "diamond"
        case .pill: return "capsule"
        default: return "rectangle"
        }
    }
}
