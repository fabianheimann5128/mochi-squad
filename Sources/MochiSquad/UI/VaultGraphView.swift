import SwiftUI

/// The vault as a net: every note a dot, every link a line. Linked notes pull together, all others push apart, so what
/// belongs together lies close; each top folder has its own colour. Hovering a dot lights it and its neighbours, a
/// click opens the note, a dot can be dragged; the net pans and zooms like the whiteboard. "Around this note" shows
/// only the note open on the page and what is two links away.
///
/// Without a pointer: with keyboard navigation on, the net takes focus and lights a dot the way hovering does; the
/// arrow keys walk to the next dot in that direction, Return (or Space) opens the note, Escape lets go. VoiceOver reads
/// every dot as an element of its own (name, folder, number of links) whose action opens the note.
struct VaultGraphView: View {
    @ObservedObject var vault: Vault
    /// The note open on the page (for "around this note").
    let current: String?
    let open: (String) -> Void

    @StateObject private var sim = GraphSimulation()
    @State private var scale: CGFloat = 1
    @State private var pan: CGSize = .zero
    @State private var panStart: CGSize?
    @State private var hovered: String?
    /// The dot chosen with the keyboard; it is lit like a hovered one.
    @State private var selected: String?
    @FocusState private var focused: Bool
    @State private var dragging: String?
    @State private var aroundCurrent = false
    @State private var showMissing = true
    @State private var hiddenFolders = Set<String>()
    @State private var pinch: CGFloat?
    /// The view's size, and whether the net was fitted into it since it was last laid out anew.
    @State private var area: CGSize = .zero
    @State private var fitted = false
    /// The colour groups, worked out once per scan or filter change (not again for every dot in every frame).
    @State private var folders = [String]()
    @Environment(\.accessibilityReduceMotion) private var still

    /// The dot that is lit: the one under the pointer, else the one chosen with the keyboard.
    private var highlighted: String? { hovered ?? selected }

    var body: some View {
        GeometryReader { area in
            ZStack(alignment: .topLeading) {
                Desk.canvas
                // Redrawn at each step of the physics (sim.tick), not on a clock.
                Canvas { context, size in
                    let _ = sim.tick
                    draw(context, size: size)
                }
                .contentShape(Rectangle())
                .gesture(dragGesture(area.size))
                .simultaneousGesture(MagnifyGesture()
                    .onChanged { value in
                        let last = pinch ?? 1
                        pinch = value.magnification
                        let anchor = CGPoint(x: value.startAnchor.x * area.size.width, y: value.startAnchor.y * area.size.height)
                        zoom(by: value.magnification / max(last, 0.01), at: anchor, size: area.size)
                    }
                    .onEnded { _ in pinch = nil })
                .onContinuousHover { phase in
                    switch phase {
                    case .active(let point): hovered = node(at: point, size: area.size)
                    case .ended: hovered = nil
                    }
                }
                .onTapGesture { location in if let id = node(at: location, size: area.size), !id.hasPrefix("?") { open(id) } }
                // Focus comes from keyboard navigation only (`.activate`), so a click still just opens or drags. The
                // lit dot shows where the focus is; a ring around the whole net would add nothing.
                .focusable(interactions: .activate)
                .focused($focused)
                .focusEffectDisabled()
                .onKeyPress(keys: [.upArrow, .downArrow, .leftArrow, .rightArrow]) { press in walk(press.key, size: area.size) }
                .onKeyPress(.return) { openSelected() }
                .onKeyPress(.space) { openSelected() }
                .onKeyPress(.escape) {
                    guard selected != nil else { return .ignored }
                    selected = nil
                    return .handled
                }
                .onChange(of: focused) { _, now in
                    if now { if selected == nil { choose(firstChoice(), size: area.size) } } else { selected = nil }
                }
                // VoiceOver: the net is a group with one element per dot, placed where the dot is drawn. The dots are
                // renewed when the net rests (sim.map), and pan and zoom move them as one, so a moving net or a drag
                // does not rebuild a thousand elements per frame.
                .accessibilityElement(children: .contain)
                .accessibilityLabel(t("Memory net", "Gedächtnisnetz"))
                .accessibilityChildren {
                    GraphAccessibilityDots(map: sim.map, open: open).equatable()
                        .frame(width: 0, height: 0, alignment: .topLeading)
                        .scaleEffect(scale, anchor: .topLeading)
                        .offset(x: area.size.width / 2 + pan.width, y: area.size.height / 2 + pan.height)
                        .frame(width: area.size.width, height: area.size.height, alignment: .topLeading)
                }
                controls.padding(14)
                if let highlighted { label(for: highlighted).padding(14).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading) }
            }
            .onAppear { self.area = area.size; rebuild() }
            .onDisappear { sim.stop() }
            .onChange(of: area.size) { _, size in self.area = size }
            // The physics runs off the main thread while the net moves or a dot is held (GraphSimulation); each step
            // that arrives here only redraws. Soon after a new layout begins, and again when it rests: the net fills
            // the view.
            .onChange(of: sim.tick) { _, _ in followLayout() }
            .onChange(of: vault.scan.graph) { _, _ in rebuild() }
            .onChange(of: aroundCurrent) { _, _ in rebuild() }
            .onChange(of: showMissing) { _, _ in rebuild() }
            .onChange(of: hiddenFolders) { _, _ in rebuild() }
            .onChange(of: still) { _, _ in fitted = false; rebuild() }
        }
    }

    // MARK: Drawing

    private func screen(_ point: CGPoint, _ size: CGSize) -> CGPoint {
        CGPoint(x: size.width / 2 + pan.width + point.x * scale, y: size.height / 2 + pan.height + point.y * scale)
    }

    private func draw(_ context: GraphicsContext, size: CGSize) {
        let focus = highlighted
        // By index: the arrays of the simulation, no lookups by name per dot and frame.
        var lit = Set<Int>()
        if let focus, let index = sim.index[focus] {
            lit.insert(index)
            for neighbour in sim.neighbours[focus] ?? [] { if let other = sim.index[neighbour] { lit.insert(other) } }
        }
        let points = sim.points
        // Lines first.
        for link in sim.links {
            let a = points[link.a], b = points[link.b]
            var path = Path()
            path.move(to: screen(a, size)); path.addLine(to: screen(b, size))
            let active = focus != nil && lit.contains(link.a) && lit.contains(link.b)
            let opacity = focus == nil ? 0.28 : (active ? 0.85 : 0.06)
            context.stroke(path, with: .color(active ? Desk.accent.opacity(opacity) : Color.white.opacity(opacity)), lineWidth: active ? 1.6 : 1)
        }
        for index in points.indices {
            let center = screen(points[index], size)
            guard center.x > -40, center.y > -40, center.x < size.width + 40, center.y < size.height + 40 else { continue }
            let id = sim.ids[index]
            let missing = sim.missing[index], degree = sim.degree[index]
            let radius = (missing ? 3 : 4 + min(9, sqrt(CGFloat(degree)) * 2.2)) * max(0.6, min(scale, 1.6))
            let dimmed = focus != nil && !lit.contains(index)
            let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
            context.fill(Path(ellipseIn: rect), with: .color(sim.colours[index].opacity(dimmed ? 0.18 : (missing ? 0.6 : 1))))
            if id == current { context.stroke(Path(ellipseIn: rect.insetBy(dx: -3, dy: -3)), with: .color(.white.opacity(0.85)), lineWidth: 1.5) }
            // Names show when zoomed in, for the lit dots, and for the well-linked ones.
            let showName = scale > 1.15 || lit.contains(index) || degree >= 4 || id == current
            if showName, !dimmed {
                context.draw(Text(GraphSimulation.name(of: id)).font(.system(size: 11, weight: id == focus ? .semibold : .regular))
                                .foregroundStyle(Color.white.opacity(id == focus ? 1 : 0.72)),
                             at: CGPoint(x: center.x, y: center.y + radius + 9), anchor: .center)
            }
        }
    }

    // MARK: Controls

    private var controls: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                if current != nil {
                    toggle(t("Around this note", "Um diese Notiz"), "scope", $aroundCurrent)
                }
                toggle(t("Missing notes", "Fehlende Notizen"), "circle.dotted", $showMissing)
                Button { sim.shake(); fitted = false } label: {
                    Label(t("Arrange again", "Neu ordnen"), systemImage: "arrow.triangle.2.circlepath").font(.system(size: 12, weight: .medium))
                        .padding(.horizontal, 10).frame(height: 28).background(Desk.card, in: Capsule()).overlay { Capsule().strokeBorder(Desk.edge) }
                }.buttonStyle(.press)
            }
            // The folders and their colours; a click hides or shows one.
            FlowRow(spacing: 6) {
                ForEach(folders, id: \.self) { folder in
                    let hidden = hiddenFolders.contains(folder)
                    Button {
                        if hidden { hiddenFolders.remove(folder) } else { hiddenFolders.insert(folder) }
                    } label: {
                        HStack(spacing: 5) {
                            Circle().fill(GraphSimulation.colour(of: folder, in: folders)).frame(width: 8, height: 8)
                            Text(folder.isEmpty ? t("Top level", "Oberste Ebene") : folder).font(.system(size: 11.5)).lineLimit(1)
                        }
                        .foregroundStyle(hidden ? Desk.faint : Desk.text).opacity(hidden ? 0.5 : 1)
                        .padding(.horizontal, 8).frame(height: 24).background(Desk.card.opacity(0.9), in: Capsule())
                    }.buttonStyle(.press).help(hidden ? t("Show", "Zeigen") : t("Hide", "Ausblenden"))
                }
            }.frame(maxWidth: 520, alignment: .leading)
        }
    }

    private func toggle(_ title: String, _ symbol: String, _ value: Binding<Bool>) -> some View {
        Button { value.wrappedValue.toggle() } label: {
            Label(title, systemImage: symbol).font(.system(size: 12, weight: .medium))
                .foregroundStyle(value.wrappedValue ? Desk.onPrimary : Desk.text)
                .padding(.horizontal, 10).frame(height: 28)
                .background(value.wrappedValue ? Desk.primary : Desk.card, in: Capsule())
                .overlay { Capsule().strokeBorder(value.wrappedValue ? .clear : Desk.edge) }
        }.buttonStyle(.press)
    }

    private func label(for id: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(GraphSimulation.name(of: id)).font(.system(size: 13, weight: .semibold))
            Text(GraphSimulation.detail(of: id, links: sim.neighbours[id]?.count ?? 0))
                .font(.system(size: 11.5)).foregroundStyle(Desk.dim)
        }
        .padding(.horizontal, 12).padding(.vertical, 8).background(Desk.dialog.opacity(0.95), in: RoundedRectangle(cornerRadius: 10))
        .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(Desk.edge) }
        .allowsHitTesting(false)
    }

    // MARK: Interaction

    private func node(at point: CGPoint, size: CGSize) -> String? {
        var best: (Int, CGFloat)?
        for (index, position) in sim.points.enumerated() {
            let center = screen(position, size)
            let distance = hypot(center.x - point.x, center.y - point.y)
            if distance < 14, distance < (best?.1 ?? .infinity) { best = (index, distance) }
        }
        return best.map { sim.ids[$0.0] }
    }

    /// On a dot: that dot follows the pointer; elsewhere: the net moves.
    private func dragGesture(_ size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 2)
            .onChanged { value in
                if dragging == nil, panStart == nil {
                    if let id = node(at: value.startLocation, size: size) { dragging = id } else { panStart = pan }
                }
                if let dragging {
                    let x = (value.location.x - size.width / 2 - pan.width) / scale, y = (value.location.y - size.height / 2 - pan.height) / scale
                    sim.hold(dragging, at: CGPoint(x: x, y: y))
                } else if let panStart {
                    pan = CGSize(width: panStart.width + value.translation.width, height: panStart.height + value.translation.height)
                }
            }
            .onEnded { _ in
                if let dragging { sim.release(dragging) }
                dragging = nil; panStart = nil
            }
    }

    private func zoom(by factor: CGFloat, at anchor: CGPoint, size: CGSize) {
        let next = min(max(scale * factor, 0.15), 4)
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        pan = CGSize(width: (anchor.x - center.x) - (anchor.x - center.x - pan.width) * next / scale,
                     height: (anchor.y - center.y) - (anchor.y - center.y - pan.height) * next / scale)
        scale = next
    }

    /// The first dot the keyboard lands on: the note open on the page, else the best-linked one.
    private func firstChoice() -> String? {
        if let current, sim.index[current] != nil { return current }
        return sim.degree.indices.max { (sim.degree[$0], $1) < (sim.degree[$1], $0) }.map { sim.ids[$0] }
    }

    /// Lights a dot for the keyboard; one outside the view is brought into it.
    private func choose(_ id: String?, size: CGSize) {
        selected = id
        guard let id, let point = sim.position(of: id) else { return }
        let center = screen(point, size)
        // The controls take the top, the name card the bottom left.
        guard center.x < 40 || center.y < 120 || center.x > size.width - 40 || center.y > size.height - 80 else { return }
        let apply = { pan = CGSize(width: -point.x * scale, height: -point.y * scale + 40) }
        if still { apply() } else { withAnimation(.easeInOut(duration: 0.3), apply) }
    }

    private func walk(_ key: KeyEquivalent, size: CGSize) -> KeyPress.Result {
        guard let from = selected ?? firstChoice(), let start = sim.index[from] else { return .ignored }
        let direction: CGVector
        switch key {
        case .upArrow: direction = CGVector(dx: 0, dy: -1)
        case .downArrow: direction = CGVector(dx: 0, dy: 1)
        case .leftArrow: direction = CGVector(dx: -1, dy: 0)
        default: direction = CGVector(dx: 1, dy: 0)
        }
        if let next = GraphSimulation.nearest(from: start, toward: direction, among: sim.points) { choose(sim.ids[next], size: size) }
        else if selected == nil { choose(from, size: size) }
        return .handled
    }

    private func openSelected() -> KeyPress.Result {
        guard let selected, !selected.hasPrefix("?") else { return .ignored }
        open(selected)
        return .handled
    }

    /// Soon after a new layout begins (45 steps), and again when it rests: the whole net fills the view.
    private func followLayout() {
        guard !fitted, dragging == nil else { return }
        if !sim.moving { fit(animated: sim.steps > 45); fitted = true }
        else if sim.steps == 45 { fit(animated: false) }
    }

    /// Zoom and centre so every dot is in view, at most 2.5× (a small vault is not blown up to giant dots).
    private func fit(animated: Bool) {
        let points = sim.points
        guard points.count > 0, area.width > 100, area.height > 100 else { return }
        let xs = points.map(\.x), ys = points.map(\.y)
        let box = CGRect(x: xs.min()!, y: ys.min()!, width: max(xs.max()! - xs.min()!, 60), height: max(ys.max()! - ys.min()!, 60))
        let room = CGSize(width: area.width - 160, height: area.height - 220)
        let next = min(max(min(room.width / box.width, room.height / box.height), 0.2), 2.5)
        let apply = {
            scale = next
            // The controls take the top: the net sits a little lower.
            pan = CGSize(width: -box.midX * next, height: -box.midY * next + 40)
        }
        if animated && !still { withAnimation(.easeInOut(duration: 0.6), apply) } else { apply() }
    }

    /// The dots and lines to show, from the vault's links and the filters.
    private func rebuild() {
        let graph = vault.scan.graph
        folders = Array(Set(graph.notes.map(GraphSimulation.folder(of:)))).sorted { $0.localizedStandardCompare($1) == .orderedAscending }
        var ids = graph.notes.filter { !hiddenFolders.contains(GraphSimulation.folder(of: $0)) }
        var edges = graph.edges.map { ($0.from, $0.to) }
        if showMissing {
            for (name, sources) in graph.missing {
                let ghost = "?" + name
                ids.append(ghost)
                edges += sources.map { ($0, ghost) }
            }
        }
        if aroundCurrent, let current {
            var keep: Set<String> = [current], frontier: Set<String> = [current]
            for _ in 0..<2 {
                let next = Set(edges.flatMap { edge -> [String] in
                    frontier.contains(edge.0) ? [edge.1] : frontier.contains(edge.1) ? [edge.0] : []
                })
                frontier = next.subtracting(keep)
                keep.formUnion(next)
            }
            ids = ids.filter(keep.contains)
        }
        let shown = Set(ids)
        // Only a different set of dots fits the view anew; a changed line or text keeps the user's zoom.
        if shown != Set(sim.ids) { fitted = false }
        sim.still = still
        sim.load(ids: ids, edges: edges.filter { shown.contains($0.0) && shown.contains($0.1) }, folders: folders)
        if let selected, !shown.contains(selected) { self.selected = nil }
    }
}

/// VoiceOver's view of the net: one element per dot, at the dot's place in the net's own coordinates (the caller
/// scales and moves the whole layer). Equal while the map is, so pan, zoom and the physics do not rebuild it.
private struct GraphAccessibilityDots: View, Equatable {
    let map: GraphMap
    let open: (String) -> Void

    static func == (a: Self, b: Self) -> Bool { a.map == b.map }

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(map.dots) { dot in
                if dot.isNote {
                    Color.clear.frame(width: 18, height: 18).position(dot.point)
                        .accessibilityElement()
                        .accessibilityLabel(dot.name)
                        .accessibilityValue(dot.detail)
                        .accessibilityAddTraits(.isButton)
                        .accessibilityAction { open(dot.id) }
                } else {
                    // A note not written yet has nothing to open; it is read, not offered as a button.
                    Color.clear.frame(width: 18, height: 18).position(dot.point)
                        .accessibilityElement()
                        .accessibilityLabel(dot.name)
                        .accessibilityValue(dot.detail)
                }
            }
        }
    }
}

/// One dot as VoiceOver reads it.
struct GraphDot: Identifiable, Sendable {
    let id: String
    let name: String
    let detail: String
    let point: CGPoint
    let isNote: Bool
}

/// The dots for VoiceOver, alphabetical; renewed when the net rests. Two maps are equal when they are the same version.
struct GraphMap: Equatable, Sendable {
    var version = 0
    var dots = [GraphDot]()
    static func == (a: Self, b: Self) -> Bool { a.version == b.version }
}

/// A line of the net, by the index of its two dots.
struct GraphLink: Sendable, Equatable {
    let a: Int
    let b: Int
}

/// The dot the pointer holds, and where.
struct GraphHold: Sendable {
    let index: Int
    let x: Double
    let y: Double
}

/// What one step of the physics hands back to the view.
struct GraphFrame: Sendable {
    let points: [CGPoint]
    let moving: Bool
    let heat: Double
}

/// The net's physics as plain numbers, so it can run on any thread: dots push each other away, links pull like springs,
/// everything drifts to the middle; it calms down over a few seconds and stops.
///
/// Pushing apart compares a dot exactly only with the dots in its own and the eight cells around it; farther cells
/// (within the same reach as before, 500 points) push as one weight at their centre. That keeps a step near-linear in
/// the number of dots instead of comparing every pair (1,000 dots: about 1,000,000 pairs before).
struct GraphPhysics: Sendable {
    var x = [Double](), y = [Double]()
    var vx = [Double](), vy = [Double]()
    var links = [GraphLink]()
    /// The colour group and number of links of each dot: what the still layout (Reduce Motion) sorts by.
    var groups = [Int]()
    var degree = [Int]()
    var held: Int?
    /// How much it still moves; 0 rests.
    var heat: Double = 1
    var moving = true

    static let repel = 2600.0, spring = 0.035, length = 70.0, gravity = 0.012, reach = 500.0

    var count: Int { x.count }
    var points: [CGPoint] { zip(x, y).map { CGPoint(x: $0, y: $1) } }

    init() {}

    init(points: [CGPoint], links: [GraphLink], groups: [Int], degree: [Int], heat: Double) {
        x = points.map { Double($0.x) }; y = points.map { Double($0.y) }
        vx = Array(repeating: 0, count: points.count); vy = vx
        self.links = links; self.groups = groups; self.degree = degree
        self.heat = heat
    }

    mutating func hold(_ hold: GraphHold) {
        guard hold.index < count else { return }
        held = hold.index
        x[hold.index] = hold.x; y[hold.index] = hold.y; vx[hold.index] = 0; vy[hold.index] = 0
        heat = max(heat, 0.3); moving = true
    }

    /// One step of the physics.
    mutating func step() {
        let n = count
        guard n > 0 else { moving = false; return }
        var fx = [Double](repeating: 0, count: n), fy = [Double](repeating: 0, count: n)
        repel(&fx, &fy)
        for i in 0..<n { fx[i] -= x[i] * Self.gravity; fy[i] -= y[i] * Self.gravity }
        for link in links where link.a < n && link.b < n {
            let dx = x[link.b] - x[link.a], dy = y[link.b] - y[link.a], d = max((dx * dx + dy * dy).squareRoot(), 0.1)
            let pull = (d - Self.length) * Self.spring
            fx[link.a] += dx / d * pull; fy[link.a] += dy / d * pull
            fx[link.b] -= dx / d * pull; fy[link.b] -= dy / d * pull
        }
        var energy = 0.0
        for i in 0..<n where i != held {
            var ux = (vx[i] + fx[i] * heat) * 0.82, uy = (vy[i] + fy[i] * heat) * 0.82
            let speed = (ux * ux + uy * uy).squareRoot()
            if speed > 30 { ux *= 30 / speed; uy *= 30 / speed }
            vx[i] = ux; vy[i] = uy
            x[i] += ux; y[i] += uy
            energy += abs(ux) + abs(uy)
        }
        heat = max(0, heat - 0.004)
        if held == nil, heat <= 0.001 || energy / Double(n) < 0.02 { moving = false; heat = 0 }
    }

    private func repel(_ fx: inout [Double], _ fy: inout [Double]) {
        // Raw buffers: this is the inner loop of the net, and checked array access makes it several times slower.
        x.withUnsafeBufferPointer { x in
            y.withUnsafeBufferPointer { y in
                fx.withUnsafeMutableBufferPointer { fx in
                    fy.withUnsafeMutableBufferPointer { fy in Self.repel(x: x, y: y, fx: fx, fy: fy) }
                }
            }
        }
    }

    private static func repel(x: UnsafeBufferPointer<Double>, y: UnsafeBufferPointer<Double>,
                              fx: UnsafeMutableBufferPointer<Double>, fy: UnsafeMutableBufferPointer<Double>) {
        let n = x.count
        guard n > 1 else { return }
        var minX = x[0], maxX = x[0], minY = y[0], maxY = y[0]
        for i in 1..<n { minX = min(minX, x[i]); maxX = max(maxX, x[i]); minY = min(minY, y[i]); maxY = max(maxY, y[i]) }
        // Cells of at least a quarter of the reach, at most 48 across (a dot dragged far away cannot make millions).
        let cell = max(reach / 4, max(maxX - minX, maxY - minY) / 48)
        let columns = Int((maxX - minX) / cell) + 1, rows = Int((maxY - minY) / cell) + 1, cells = columns * rows
        // The dots sorted by cell (counting sort): start[k]..<start[k + 1] are the dots of cell k in `order`.
        let cellOf = UnsafeMutableBufferPointer<Int>.allocate(capacity: n), order = UnsafeMutableBufferPointer<Int>.allocate(capacity: n)
        let start = UnsafeMutableBufferPointer<Int>.allocate(capacity: cells + 1), fill = UnsafeMutableBufferPointer<Int>.allocate(capacity: cells)
        let sumX = UnsafeMutableBufferPointer<Double>.allocate(capacity: cells), sumY = UnsafeMutableBufferPointer<Double>.allocate(capacity: cells)
        defer { cellOf.deallocate(); order.deallocate(); start.deallocate(); fill.deallocate(); sumX.deallocate(); sumY.deallocate() }
        start.initialize(repeating: 0); sumX.initialize(repeating: 0); sumY.initialize(repeating: 0)
        for i in 0..<n {
            let k = min(Int((x[i] - minX) / cell), columns - 1) + min(Int((y[i] - minY) / cell), rows - 1) * columns
            cellOf[i] = k; start[k + 1] += 1
        }
        for k in 0..<cells { start[k + 1] += start[k]; fill[k] = start[k] }
        for i in 0..<n {
            let k = cellOf[i]
            order[fill[k]] = i; fill[k] += 1
            sumX[k] += x[i]; sumY[k] += y[i]
        }
        let span = Int((reach / cell).rounded(.up)), reach2 = reach * reach
        for i in 0..<n {
            let column = cellOf[i] % columns, row = cellOf[i] / columns, xi = x[i], yi = y[i]
            var px = 0.0, py = 0.0
            for r in max(0, row - span)...min(rows - 1, row + span) {
                for c in max(0, column - span)...min(columns - 1, column + span) {
                    let k = r * columns + c, members = start[k + 1] - start[k]
                    guard members > 0 else { continue }
                    if abs(r - row) <= 1, abs(c - column) <= 1 {
                        for m in start[k]..<start[k + 1] {
                            let j = order[m]
                            guard j != i else { continue }
                            var dx = xi - x[j], dy = yi - y[j], d2 = dx * dx + dy * dy
                            // Two dots on the same spot: pushed apart along a fixed line (by index, so both agree).
                            if d2 < 0.01 { dx = i < j ? 1 : -1; dy = 0; d2 = 1 }
                            guard d2 < reach2 else { continue }
                            let push = repel / (d2 * d2.squareRoot())
                            px += dx * push; py += dy * push
                        }
                    } else {
                        let weight = Double(members)
                        let dx = xi - sumX[k] / weight, dy = yi - sumY[k] / weight, d2 = dx * dx + dy * dy
                        guard d2 < reach2, d2 > 1 else { continue }
                        let push = repel * weight / (d2 * d2.squareRoot())
                        px += dx * push; py += dy * push
                    }
                }
            }
            fx[i] += px; fy[i] += py
        }
    }

    /// The still layout for Reduce Motion: every colour group a disc of its own (best-linked dots in the middle, the
    /// others on a sunflower spiral), the discs side by side on a ring. Plain geometry, computed once, same every time.
    mutating func arrangeInGroups() {
        let n = count
        var members = [Int: [Int]]()
        for i in 0..<n { members[i < groups.count ? groups[i] : -1, default: []].append(i) }
        let keys = members.keys.sorted()
        let spacing = 26.0, golden = Double.pi * (3 - 5.0.squareRoot())
        var radius = [Int: Double]()
        for key in keys {
            members[key]!.sort { (degree.indices.contains($0) ? degree[$0] : 0, $1) > (degree.indices.contains($1) ? degree[$1] : 0, $0) }
            radius[key] = spacing * Double(members[key]!.count).squareRoot() + 24
        }
        // Each disc gets a share of the ring as wide as itself plus a gap; 1.6 × keeps neighbours apart (a chord is
        // shorter than its arc).
        let total = keys.reduce(0) { $0 + 2 * radius[$1]! + 40 }
        let ring = keys.count > 1 ? total * 1.6 / (2 * .pi) : 0
        var angle = 0.0
        for key in keys {
            let share = keys.count > 1 ? (2 * radius[key]! + 40) / total * 2 * .pi : 0
            let middle = angle + share / 2
            angle += share
            let cx = cos(middle) * ring, cy = sin(middle) * ring
            for (k, i) in members[key]!.enumerated() {
                let r = spacing * (Double(k) + 0.5).squareRoot(), phi = Double(k) * golden
                x[i] = cx + cos(phi) * r; y[i] = cy + sin(phi) * r
                vx[i] = 0; vy[i] = 0
            }
        }
        heat = 0; moving = false
    }
}

/// Runs the physics away from the main thread, one step per call; the view asks for the next step about 60 times a
/// second while the net moves and not at all while it rests.
actor GraphEngine {
    private var physics = GraphPhysics()

    /// Takes a new layout if there is one, moves the held dot, makes one step (or, with Reduce Motion, lays the net
    /// out still) and hands back where the dots are.
    func advance(install: GraphPhysics?, hold: GraphHold?, still: Bool) -> GraphFrame {
        if let install {
            physics = install
            if still { physics.arrangeInGroups() }
        }
        if let hold { physics.hold(hold) } else { physics.held = nil }
        if still { physics.moving = false } else if physics.moving { physics.step() }
        return GraphFrame(points: physics.points, moving: physics.moving, heat: physics.heat)
    }
}

/// The net as the view sees it: which dots and lines, where they are, their colours. The physics runs in a
/// `GraphEngine`; this side only hands it new layouts and the held dot and takes back the positions, so the main thread
/// does no more per step than store them and redraw. While the net rests nothing runs. Positions of dots seen before
/// are kept on a reload.
@MainActor final class GraphSimulation: ObservableObject {
    private(set) var ids = [String]()
    private(set) var index = [String: Int]()
    private(set) var points = [CGPoint]()
    private(set) var links = [GraphLink]()
    private(set) var neighbours = [String: Set<String>]()
    private(set) var degree = [Int]()
    /// Per dot, worked out on load: drawing does not look up the colour group again in every frame.
    private(set) var colours = [Color]()
    private(set) var missing = [Bool]()
    @Published private(set) var moving = false
    /// Counts the steps: the drawing follows it.
    @Published private(set) var tick = 0
    /// Steps since the last new layout.
    private(set) var steps = 0
    /// The dots for VoiceOver, renewed when the net comes to rest.
    @Published private(set) var map = GraphMap()
    /// With Reduce Motion the net is laid out once, by geometry, instead of drifting into place.
    var still = false

    private let engine = GraphEngine()
    /// A new layout waiting for the engine, and a count of layouts: a step that was under way for an older one is
    /// dropped.
    private var pending: GraphPhysics?
    private var generation = 0
    private var groups = [Int]()
    private var alphabetical = [Int]()
    private var heat = 0.0
    private var held: Int?
    private var heldPoint = CGPoint.zero
    private var worker: Task<Void, Never>?
    private var workerID = 0

    func position(of id: String) -> CGPoint? { index[id].map { points[$0] } }

    func load(ids: [String], edges: [(String, String)], folders: [String] = []) {
        let previous = Dictionary(zip(self.ids, points), uniquingKeysWith: { first, _ in first })
        let heldID = held.map { self.ids[$0] }
        self.ids = ids
        index = Dictionary(ids.enumerated().map { ($1, $0) }, uniquingKeysWith: { first, _ in first })
        links = edges.compactMap { edge in index[edge.0].flatMap { a in index[edge.1].map { GraphLink(a: a, b: $0) } } }
        neighbours = [:]
        degree = Array(repeating: 0, count: ids.count)
        var adjacent = Array(repeating: [Int](), count: ids.count)
        for link in links {
            neighbours[ids[link.a], default: []].insert(ids[link.b]); neighbours[ids[link.b], default: []].insert(ids[link.a])
            degree[link.a] += 1; degree[link.b] += 1
            adjacent[link.a].append(link.b); adjacent[link.b].append(link.a)
        }
        missing = ids.map { $0.hasPrefix("?") }
        let folderIndex = Dictionary(folders.enumerated().map { ($1, $0) }, uniquingKeysWith: { first, _ in first })
        groups = ids.map { $0.hasPrefix("?") ? -2 : folderIndex[Self.folder(of: $0)] ?? -1 }
        colours = ids.map { $0.hasPrefix("?") ? Color(white: 0.45) : Self.colour(of: Self.folder(of: $0), in: folders) }
        sortByName()
        // New dots start near a neighbour already placed (or on a circle), so the net grows instead of exploding.
        let radius = 40 + sqrt(CGFloat(max(ids.count, 1))) * 22
        var placed = ids.map { previous[$0] }
        for i in ids.indices where placed[i] == nil {
            if let anchor = adjacent[i].lazy.compactMap({ placed[$0] }).first {
                placed[i] = CGPoint(x: anchor.x + .random(in: -20...20), y: anchor.y + .random(in: -20...20))
            } else {
                let angle = CGFloat(i) / CGFloat(max(ids.count, 1)) * .pi * 2
                placed[i] = CGPoint(x: cos(angle) * radius + .random(in: -8...8), y: sin(angle) * radius + .random(in: -8...8))
            }
        }
        points = placed.map { $0 ?? .zero }
        held = heldID.flatMap { index[$0] }
        restart(heat: max(heat, 0.6))
    }

    /// Everything to random places, full heat; with Reduce Motion the still layout anew (it undoes dragged dots).
    func shake() {
        if !still { points = points.map { _ in CGPoint(x: .random(in: -200...200), y: .random(in: -200...200)) } }
        restart(heat: 1)
    }

    func hold(_ id: String, at point: CGPoint) {
        guard let i = index[id] else { return }
        held = i; heldPoint = point
        points[i] = point
        tick &+= 1
        // With Reduce Motion the held dot just follows the pointer; the others stay where they are.
        guard !still else { return }
        moving = true
        run()
    }

    func release(_ id: String) {
        if let held, ids.indices.contains(held), ids[held] == id { self.held = nil }
        if still { refreshMap() }
    }

    /// Stops the engine (the view is gone).
    func stop() {
        worker?.cancel(); worker = nil
    }

    private func restart(heat: Double) {
        generation += 1
        steps = 0
        pending = GraphPhysics(points: points, links: links, groups: groups, degree: degree, heat: heat)
        moving = true
        tick &+= 1
        run()
    }

    /// The loop that feeds the engine: one step, then about 16 ms rest, while the net moves, a dot is held or a new
    /// layout waits. The step itself runs in the engine (off the main thread); here it is only handed on.
    private func run() {
        guard worker == nil else { return }
        workerID &+= 1
        let id = workerID
        worker = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, self.pending != nil || self.moving || (self.held != nil && !self.still) else { break }
                let begun = ContinuousClock.now
                let install = self.pending, generation = self.generation
                self.pending = nil
                let hold = self.held.map { GraphHold(index: $0, x: Double(self.heldPoint.x), y: Double(self.heldPoint.y)) }
                let frame = await self.engine.advance(install: install, hold: hold, still: self.still)
                guard generation == self.generation, frame.points.count == self.points.count else { continue }
                self.apply(frame)
                guard self.pending != nil || self.moving || (self.held != nil && !self.still) else { break }
                // About 60 steps a second: the time the step took counts towards the 16 ms.
                try? await Task.sleep(until: begun + .milliseconds(16), clock: .continuous)
            }
            if self?.workerID == id { self?.worker = nil }
        }
    }

    private func apply(_ frame: GraphFrame) {
        heat = frame.heat
        steps += 1
        var next = frame.points
        // The pointer may have moved on while the step ran: the held dot stays under it.
        if let held, next.indices.contains(held) { next[held] = heldPoint }
        points = next
        moving = frame.moving
        tick &+= 1
        if !moving { refreshMap() }
    }

    /// VoiceOver lists the dots alphabetically. Sorting a thousand names the way Finder does takes long enough to
    /// matter, so it happens off the main thread; until it is back the map keeps the order of the dots.
    private func sortByName() {
        let names = ids.map(Self.name(of:)), ids = self.ids
        alphabetical = Array(ids.indices)
        Task { [weak self] in
            let order = await Task.detached(priority: .utility) {
                names.indices.sorted { names[$0].localizedStandardCompare(names[$1]) == .orderedAscending }
            }.value
            guard let self, self.ids == ids else { return }
            self.alphabetical = order
            if !self.moving { self.refreshMap() }
        }
    }

    private func refreshMap() {
        map = GraphMap(version: map.version &+ 1, dots: alphabetical.map { i in
            GraphDot(id: ids[i], name: Self.name(of: ids[i]), detail: Self.detail(of: ids[i], links: neighbours[ids[i]]?.count ?? 0),
                     point: points[i], isNote: !missing[i])
        })
    }

    // MARK: Keyboard

    /// The dot to go to from dot `start` in `direction` (a unit vector): the nearest one ahead, where a dot off to the
    /// side counts twice its sideways distance, so the arrow keys follow the picture rather than the list.
    nonisolated static func nearest(from start: Int, toward direction: CGVector, among points: [CGPoint]) -> Int? {
        guard points.indices.contains(start) else { return nil }
        let origin = points[start]
        var best: (Int, CGFloat)?
        for (i, point) in points.enumerated() where i != start {
            let dx = point.x - origin.x, dy = point.y - origin.y
            let ahead = dx * direction.dx + dy * direction.dy
            guard ahead > 0.5 else { continue }
            let score = ahead + abs(dx * direction.dy - dy * direction.dx) * 2
            if score < (best?.1 ?? .infinity) { best = (i, score) }
        }
        return best?.0
    }

    // MARK: Names and colours

    /// The group a note is coloured by: its top folder, and inside "02 Squads" the squad itself.
    nonisolated static func folder(of id: String) -> String {
        if id.hasPrefix("?") { return "" }
        let folders = id.split(separator: "/").dropLast().map(String.init)
        if folders.first == VaultLayout.squads, folders.count > 1 { return folders[1] }
        return folders.first ?? ""
    }

    nonisolated static func name(of id: String) -> String {
        if id.hasPrefix("?") { return String(id.dropFirst()) }
        return ((id as NSString).lastPathComponent as NSString).deletingPathExtension
    }

    /// The line under a dot's name: its folder and links, or for a note not written yet, how often it is linked.
    static func detail(of id: String, links: Int) -> String {
        id.hasPrefix("?") ? t("Not written yet – linked from \(links)", "Noch nicht geschrieben – verlinkt von \(links)")
            : (id as NSString).deletingLastPathComponent + (links == 1 ? t(" · 1 link", " · 1 Verbindung") : t(" · \(links) links", " · \(links) Verbindungen"))
    }

    static func colour(of folder: String, in folders: [String]) -> Color {
        let palette: [Color] = [Color(red: 0.49, green: 0.62, blue: 1.0), Color(red: 0.98, green: 0.62, blue: 0.36), Color(red: 0.43, green: 0.82, blue: 0.55),
                                Color(red: 0.86, green: 0.49, blue: 0.93), Color(red: 0.98, green: 0.82, blue: 0.36), Color(red: 0.36, green: 0.82, blue: 0.86),
                                Color(red: 0.98, green: 0.47, blue: 0.55), Color(red: 0.70, green: 0.75, blue: 0.82)]
        guard !folder.isEmpty, let index = folders.firstIndex(of: folder) else { return Color(white: 0.82) }
        return palette[index % palette.count]
    }
}

/// Lays chips in rows, wrapping where the room ends.
struct FlowRow: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, line: CGFloat = 0, widest: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width { x = 0; y += line + spacing; line = 0 }
            x += size.width + spacing; line = max(line, size.height); widest = max(widest, x - spacing)
        }
        return CGSize(width: min(widest, width), height: y + line)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, line: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX { x = bounds.minX; y += line + spacing; line = 0 }
            view.place(at: CGPoint(x: x, y: y), proposal: .unspecified)
            x += size.width + spacing; line = max(line, size.height)
        }
    }
}
