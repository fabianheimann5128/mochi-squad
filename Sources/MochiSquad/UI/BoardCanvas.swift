import AppKit
import Charts
import SwiftUI

// MARK: - The board's file, live

/// One whiteboard file: read again the moment the agent writes it (checked several times a second), and written when
/// the user moves, edits or adds a card. Every change glides into place.
@MainActor final class BoardModel: ObservableObject {
    let file: URL
    @Published private(set) var doc = BoardDoc()
    @Published private(set) var plan = BoardPlan()
    /// Branch colours of a mind map, so a branch reads as one.
    @Published private(set) var tints = [String: String]()
    @Published private(set) var missing = false
    /// The file is there but is not a board right now (the agent is mid-write, or wrote something else).
    @Published private(set) var unreadable = false
    /// When the agent last changed the board: the "drawing" sign shows for a few seconds.
    @Published private(set) var drawnAt: Date?
    private var stamp: String?
    private var loop: Task<Void, Never>?

    init(file: URL) {
        self.file = file
        if let doc = BoardDoc.read(file) { set(doc, animated: false) }
        stamp = Self.stamp(file)
        missing = stamp == nil
    }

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

    private func poll() {
        let now = Self.stamp(file)
        guard now != stamp else { return }
        stamp = now
        missing = now == nil
        guard now != nil else { return }
        if let doc = BoardDoc.read(file) {
            unreadable = false
            if doc != self.doc { drawnAt = Date(); set(doc, animated: true) }
        } else {
            unreadable = true
        }
    }

    private func set(_ doc: BoardDoc, animated: Bool) {
        let apply = {
            self.doc = doc
            self.plan = BoardPlan.make(doc)
            self.tints = Self.branchTints(doc, plan: self.plan)
        }
        if animated { withAnimation(.spring(response: 0.6, dampingFraction: 0.82), apply) } else { apply() }
    }

    /// The user's change: drawn at once, then written for the agent to read.
    func change(_ edit: (inout BoardDoc) -> Void) {
        var next = doc
        edit(&next)
        next.clean()
        guard next != doc else { return }
        set(next, animated: true)
        try? next.data().write(to: file, options: .atomic)
        stamp = Self.stamp(file)
        missing = false
        unreadable = false
    }

    func freeID(_ base: String) -> String {
        let taken = Set(doc.nodes.map(\.id))
        var counter = doc.nodes.count + 1
        while taken.contains("\(base)\(counter)") { counter += 1 }
        return "\(base)\(counter)"
    }

    static func stamp(_ file: URL) -> String? {
        guard let values = try? file.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey]) else { return nil }
        return "\(values.contentModificationDate?.timeIntervalSince1970 ?? 0)-\(values.fileSize ?? 0)"
    }

    /// Mind map: each first branch gets a colour of its own, which its twigs keep unless they name one.
    static func branchTints(_ doc: BoardDoc, plan: BoardPlan) -> [String: String] {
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

    func attach() {
        guard monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.scrollWheel, .magnify]) { [weak self] event in
            MainActor.assumeIsolated {
                guard let self, self.hovering else { return event }
                switch event.type {
                case .magnify:
                    self.zoom(by: 1 + event.magnification, at: self.pointer)
                case .scrollWheel:
                    if event.modifierFlags.contains(.command) || !event.hasPreciseScrollingDeltas {
                        let step = event.hasPreciseScrollingDeltas ? 0.012 : 0.1
                        self.zoom(by: 1 + event.scrollingDeltaY * step, at: self.pointer)
                    } else {
                        self.pan.width += event.scrollingDeltaX
                        self.pan.height += event.scrollingDeltaY
                    }
                default: return event
                }
                self.moved = true
                return nil
            }
        }
    }

    func detach() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }

    func zoom(by factor: CGFloat, at point: CGPoint) {
        let next = min(max(scale * factor, Self.range.lowerBound), Self.range.upperBound)
        guard next != scale else { return }
        pan = CGSize(width: point.x - (point.x - pan.width) * next / scale, height: point.y - (point.y - pan.height) * next / scale)
        scale = next
    }

    /// Everything drawn in view, not larger than life.
    func fit(_ rect: CGRect, animated: Bool) {
        guard size.width > 40, size.height > 40 else { return }
        let target = rect.insetBy(dx: -70, dy: -70)
        let next = min(max(min(size.width / target.width, (size.height - 70) / target.height), Self.range.lowerBound), 1.15)
        let apply = {
            self.scale = next
            self.pan = CGSize(width: self.size.width / 2 - next * target.midX, height: (self.size.height - 60) / 2 - next * target.midY)
        }
        if animated { withAnimation(.spring(response: 0.7, dampingFraction: 0.86), apply) } else { apply() }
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
    @FocusState private var focused: Bool
    @FocusState private var fieldFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var still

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
                if model.doc.nodes.isEmpty { empty.frame(width: area.size.width, height: area.size.height) }
                VStack {
                    HStack { status; Spacer() }.padding(14)
                    Spacer()
                    toolbar.padding(.bottom, 16)
                }.frame(width: area.size.width, height: area.size.height)
            }
            .frame(width: area.size.width, height: area.size.height, alignment: .topLeading)
            .clipped()
            .background(Desk.canvas)
            .onContinuousHover { phase in
                switch phase {
                case .active(let point): camera.hovering = true; camera.pointer = point
                case .ended: camera.hovering = false
                }
            }
            .onAppear {
                camera.size = area.size
                camera.fit(model.plan.bounds, animated: false)
                camera.attach()
                model.start()
            }
            .onDisappear { camera.detach(); model.stop() }
            .onChange(of: area.size) { _, size in
                camera.size = size
                if !camera.moved { camera.fit(model.plan.bounds, animated: false) }
            }
            // While the agent draws, the view follows what it adds, unless the user took the camera.
            .onChange(of: model.plan.bounds) { _, bounds in if !camera.moved { camera.fit(bounds, animated: !still) } }
        }
        .focusable()
        .focused($focused)
        .focusEffectDisabled()
        .onKeyPress(keys: [.delete, .deleteForward]) { _ in
            guard editing == nil, let id = selected else { return .ignored }
            remove(id)
            return .handled
        }
        .onKeyPress(.escape) {
            if editing != nil { editing = nil; return .handled }
            if selected != nil { selected = nil; return .handled }
            return .ignored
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
                    EdgeShape(from: moved(from), to: moved(to), arrow: model.doc.arrangement == .steps, curved: true)
                        .stroke(tint(edge.to).opacity(0.55), style: StrokeStyle(lineWidth: model.doc.arrangement == .mindmap ? 2.5 : 2, lineCap: .round))
                }
            }
            ForEach(model.doc.edges ?? []) { edge in
                if let from = frames[edge.from], let to = frames[edge.to] {
                    EdgeShape(from: moved(from), to: moved(to), arrow: true, curved: true)
                        .stroke(Color(white: 0.85).opacity(0.6), style: StrokeStyle(lineWidth: 1.8, lineCap: .round, dash: edge.dashed == true ? [6, 5] : []))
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
        }
        .frame(width: max(bounds.width, 1), height: max(bounds.height, 1), alignment: .topLeading)
    }

    /// Frames with the card being dragged where the pointer is.
    private var liveFrames: [String: CGRect] {
        var frames = model.plan.frames
        if let drag, let frame = frames[drag.id] { frames[drag.id] = frame.offsetBy(dx: drag.by.width, dy: drag.by.height) }
        return frames
    }

    private func tint(_ id: String) -> Color {
        let node = model.doc.nodes.first { $0.id == id }
        return BoardColor.named(node?.color ?? model.tints[id]) ?? Color(white: 0.75)
    }

    private func card(_ node: BoardDoc.Node, frame: CGRect) -> some View {
        let central = node.id == (model.doc.center ?? model.doc.nodes.first?.id) && [.mindmap, .rings].contains(model.doc.arrangement)
        return BoardCard(node: node, size: frame.size, tint: BoardColor.named(node.color ?? model.tints[node.id]),
                         central: central, number: model.plan.numbers[node.id], selected: selected == node.id)
            .overlay {
                if editing == node.id {
                    TextField("", text: $draft, axis: .vertical)
                        .textFieldStyle(.plain).font(.system(size: 14, weight: .medium)).multilineTextAlignment(.center)
                        .foregroundStyle(node.kind == .sticky ? Color.black.opacity(0.85) : Desk.text)
                        .padding(12).frame(width: frame.width, height: frame.height)
                        .background((node.kind == .sticky ? Color.white : Desk.dialog).opacity(0.94), in: RoundedRectangle(cornerRadius: 12))
                        .focused($fieldFocused).onSubmit(finishEditing)
                        .onAppear { fieldFocused = true }
                }
            }
            .zIndex(drag?.id == node.id ? 2 : selected == node.id ? 1 : 0)
            .scaleEffect(drag?.id == node.id ? 1.04 : 1)
            .shadow(color: .black.opacity(drag?.id == node.id ? 0.45 : 0), radius: 18, y: 10)
            .onTapGesture(count: 2) { startEditing(node) }
            .onTapGesture { tapped(node.id) }
            .gesture(DragGesture(minimumDistance: 3)
                .onChanged { value in
                    if selected != node.id { selected = node.id }
                    drag = (node.id, CGSize(width: value.translation.width / camera.scale, height: value.translation.height / camera.scale))
                }
                .onEnded { value in
                    let by = CGSize(width: value.translation.width / camera.scale, height: value.translation.height / camera.scale)
                    let place = frame.offsetBy(dx: by.width, dy: by.height).origin
                    drag = nil
                    model.change { doc in
                        guard let index = doc.nodes.firstIndex(where: { $0.id == node.id }) else { return }
                        doc.nodes[index].x = (place.x * 10).rounded() / 10
                        doc.nodes[index].y = (place.y * 10).rounded() / 10
                    }
                })
            .contextMenu { menu(for: node) }
            .help(t("Double-click to edit · ⇧-click another card to connect · ⌫ deletes",
                    "Doppelklick bearbeitet · ⇧-Klick auf eine andere Karte verbindet · ⌫ löscht"))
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
        // ⇧-click: a connection from the chosen card to this one.
        if NSEvent.modifierFlags.contains(.shift), let from = selected, from != id {
            model.change { doc in
                var edges = doc.edges ?? []
                if !edges.contains(where: { $0.from == from && $0.to == id }) { edges.append(.init(from: from, to: id)) }
                doc.edges = edges
            }
        }
        selected = id
    }

    private func startEditing(_ node: BoardDoc.Node) {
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
        selected = nil
        model.change { doc in
            doc.nodes.removeAll { $0.id == id }
            doc.edges?.removeAll { $0.from == id || $0.to == id }
            for i in doc.nodes.indices where doc.nodes[i].parent == id { doc.nodes[i].parent = nil }
        }
    }

    /// A new note where the user double-clicked (or in the middle), right away in edit mode.
    private func addSticky(at point: CGPoint? = nil, shape: String = "sticky") {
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

    private var panning: some Gesture {
        DragGesture(minimumDistance: 2)
            .onChanged { value in
                let start = panStart ?? camera.pan
                if panStart == nil { panStart = camera.pan }
                camera.pan = CGSize(width: start.width + value.translation.width, height: start.height + value.translation.height)
                camera.moved = true
            }
            .onEnded { _ in panStart = nil }
    }

    @ViewBuilder private var status: some View {
        TimelineView(.periodic(from: .now, by: 1)) { moment in
            if model.unreadable {
                note("exclamationmark.triangle", t("The file is not a board right now.", "Die Datei ist gerade keine Tafel."), Desk.warning)
            } else if model.missing {
                note("doc.questionmark", t("The board's file is gone.", "Die Datei der Tafel ist weg."), Desk.warning)
            } else if let drawn = model.drawnAt, moment.date.timeIntervalSince(drawn) < 4 {
                note("pencil.tip", t("\(artist) is drawing …", "\(artist) zeichnet …"), Desk.accent)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(.easeOut(duration: 0.3), value: model.drawnAt)
    }

    private func note(_ symbol: String, _ text: String, _ colour: Color) -> some View {
        Label(text, systemImage: symbol).font(.system(size: 12, weight: .medium)).foregroundStyle(colour)
            .padding(.horizontal, 11).padding(.vertical, 6).background(Desk.glass, in: Capsule()).overlay { Capsule().strokeBorder(Desk.glassStroke) }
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

    private var toolbar: some View {
        HStack(spacing: 2) {
            tool("note.text.badge.plus", t("Add a sticky note", "Zettel hinzufügen")) { addSticky() }
            tool("square.badge.plus", t("Add a box", "Kasten hinzufügen")) { addSticky(shape: "box") }
            divider
            Menu {
                ForEach(BoardDoc.Arrangement.allCases, id: \.self) { arrangement in
                    Button { arrange(arrangement) } label: {
                        Label(Self.name(arrangement), systemImage: Self.symbol(arrangement))
                    }
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: Self.symbol(model.doc.arrangement)).font(.system(size: 12.5, weight: .medium))
                    Text(Self.name(model.doc.arrangement)).font(.system(size: 12.5, weight: .medium))
                }.foregroundStyle(Desk.text).padding(.horizontal, 10).frame(height: 30).contentShape(Rectangle())
            }
            .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
            .help(t("How the board is arranged", "Wie die Tafel angeordnet ist"))
            divider
            tool("minus", t("Zoom out", "Verkleinern")) { zoom(1 / 1.25) }
            Text("\(Int((camera.scale * 100).rounded())) %").font(.system(size: 11.5, weight: .medium).monospacedDigit())
                .foregroundStyle(Desk.dim).frame(width: 44)
            tool("plus", t("Zoom in", "Vergrößern")) { zoom(1.25) }
            tool("arrow.down.right.and.arrow.up.left", t("Show everything", "Alles zeigen")) { camera.moved = false; camera.fit(model.plan.bounds, animated: true) }
            divider
            tool("square.and.arrow.down", t("Save as picture in the squad folder", "Als Bild im Squad-Ordner sichern")) { exportPicture() }
        }
        .padding(.horizontal, 6).frame(height: 40)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay { Capsule().strokeBorder(Desk.glassStroke) }
        .shadow(color: .black.opacity(0.35), radius: 16, y: 6)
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
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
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

    /// The whole board as a PNG beside the board's file, shown in the Finder.
    private func exportPicture() {
        let renderer = ImageRenderer(content: content.padding(60).background(Desk.canvas).environment(\.colorScheme, .dark))
        renderer.scale = 2
        guard let image = renderer.nsImage, let tiff = image.tiffRepresentation,
              let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) else { return }
        let name = model.file.lastPathComponent.replacingOccurrences(of: BoardDoc.suffix, with: "")
        let target = Attachments.freeName(for: name + ".png", in: model.file.deletingLastPathComponent())
        guard (try? png.write(to: target, options: .atomic)) != nil else { return }
        NSWorkspace.shared.activateFileViewerSelecting([target])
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

/// A line from one card to another that glides along when they move.
struct EdgeShape: Shape {
    var from: CGRect
    var to: CGRect
    var arrow: Bool
    var curved: Bool

    var animatableData: AnimatablePair<AnimatablePair<CGFloat, CGFloat>, AnimatablePair<CGFloat, CGFloat>> {
        get { AnimatablePair(AnimatablePair(from.midX, from.midY), AnimatablePair(to.midX, to.midY)) }
        set {
            from = CGRect(x: newValue.first.first - from.width / 2, y: newValue.first.second - from.height / 2, width: from.width, height: from.height)
            to = CGRect(x: newValue.second.first - to.width / 2, y: newValue.second.second - to.height / 2, width: to.width, height: to.height)
        }
    }

    /// Where the line from the middle towards `point` leaves the rectangle.
    static func border(_ rect: CGRect, toward point: CGPoint, gap: CGFloat) -> CGPoint {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let dx = point.x - center.x, dy = point.y - center.y
        guard dx != 0 || dy != 0 else { return center }
        let sx = dx == 0 ? .infinity : (rect.width / 2 + gap) / abs(dx)
        let sy = dy == 0 ? .infinity : (rect.height / 2 + gap) / abs(dy)
        let s = min(sx, sy)
        return CGPoint(x: center.x + dx * s, y: center.y + dy * s)
    }

    func path(in _: CGRect) -> Path {
        let a = CGPoint(x: from.midX, y: from.midY), b = CGPoint(x: to.midX, y: to.midY)
        let start = Self.border(from, toward: b, gap: 4)
        let end = Self.border(to, toward: a, gap: arrow ? 7 : 4)
        var path = Path()
        path.move(to: start)
        let direction: CGPoint
        if curved {
            let horizontal = abs(end.x - start.x) > abs(end.y - start.y)
            let c1 = horizontal ? CGPoint(x: (start.x + end.x) / 2, y: start.y) : CGPoint(x: start.x, y: (start.y + end.y) / 2)
            let c2 = horizontal ? CGPoint(x: (start.x + end.x) / 2, y: end.y) : CGPoint(x: end.x, y: (start.y + end.y) / 2)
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
            path.move(to: CGPoint(x: end.x - ux * size - uy * size * 0.6, y: end.y - uy * size + ux * size * 0.6))
            path.addLine(to: end)
            path.addLine(to: CGPoint(x: end.x - ux * size + uy * size * 0.6, y: end.y - uy * size - ux * size * 0.6))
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
                if selected {
                    RoundedRectangle(cornerRadius: node.kind == .circle ? size.width / 2 : 16)
                        .strokeBorder(Desk.accent, lineWidth: 2).padding(-5)
                }
            }
            .animation(.spring(response: 0.3, dampingFraction: 0.8), value: selected)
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
            label.foregroundStyle(Color.black.opacity(0.82)).padding(14)
                .frame(width: size.width, height: size.height)
                // A touch of white over the colour: paper, not paint.
                .background { ZStack { RoundedRectangle(cornerRadius: 4).fill(paper); RoundedRectangle(cornerRadius: 4).fill(Color.white.opacity(0.22)) } }
                .overlay(alignment: .top) { Rectangle().fill(Color.black.opacity(0.06)).frame(height: 16) }
                .shadow(color: .black.opacity(0.35), radius: 8, y: 5)
                .rotationEffect(.degrees(Double(node.id.unicodeScalars.reduce(0) { $0 + Int($1.value) } % 5 - 2) * 0.6))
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
            label.foregroundStyle(Desk.text).padding(.horizontal, 16)
                .frame(width: size.width, height: size.height)
                .background(colour.opacity(0.2), in: Capsule())
                .overlay { Capsule().strokeBorder(colour.opacity(0.6), lineWidth: 1.2) }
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
