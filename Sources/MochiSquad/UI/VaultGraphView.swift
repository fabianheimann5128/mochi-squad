import SwiftUI

/// The vault as a net: every note a dot, every link a line. Linked notes pull together, all others push apart, so what
/// belongs together lies close; each top folder has its own colour. Hovering a dot lights it and its neighbours, a
/// click opens the note, a dot can be dragged; the net pans and zooms like the whiteboard. "Around this note" shows
/// only the note open on the page and what is two links away.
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
    @State private var dragging: String?
    @State private var aroundCurrent = false
    @State private var showMissing = true
    @State private var hiddenFolders = Set<String>()
    @State private var pinch: CGFloat?
    /// The view's size, and whether the net was fitted into it since it was last laid out anew.
    @State private var area: CGSize = .zero
    @State private var fitted = false
    @Environment(\.accessibilityReduceMotion) private var still

    private var folders: [String] {
        Array(Set(vault.scan.graph.notes.map(GraphSimulation.folder(of:)))).sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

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
                controls.padding(14)
                if let hovered { label(for: hovered).padding(14).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading) }
            }
            .onAppear { self.area = area.size; rebuild() }
            .onChange(of: area.size) { _, size in self.area = size }
            // The physics runs only while the net moves or a dot is held, about 60 steps a second.
            .task(id: sim.moving || dragging != nil) {
                var steps = 0
                while !Task.isCancelled, sim.moving || dragging != nil {
                    sim.step(still: still)
                    steps += 1
                    // Soon after a new layout begins, and again when it rests: the whole net fills the view.
                    if !fitted, dragging == nil, steps == 45 || !sim.moving { fit(animated: steps > 45) }
                    try? await Task.sleep(for: .milliseconds(16))
                }
                if !fitted, dragging == nil { fit(animated: true); fitted = true }
            }
            .onChange(of: vault.scan.graph) { _, _ in rebuild() }
            .onChange(of: aroundCurrent) { _, _ in rebuild() }
            .onChange(of: showMissing) { _, _ in rebuild() }
            .onChange(of: hiddenFolders) { _, _ in rebuild() }
        }
    }

    // MARK: Drawing

    private func screen(_ point: CGPoint, _ size: CGSize) -> CGPoint {
        CGPoint(x: size.width / 2 + pan.width + point.x * scale, y: size.height / 2 + pan.height + point.y * scale)
    }

    private func draw(_ context: GraphicsContext, size: CGSize) {
        let lit: Set<String> = hovered.map { Set([$0]).union(sim.neighbours[$0] ?? []) } ?? []
        // Lines first.
        for edge in sim.edges {
            guard let a = sim.position[edge.0], let b = sim.position[edge.1] else { continue }
            var path = Path()
            path.move(to: screen(a, size)); path.addLine(to: screen(b, size))
            let active = hovered != nil && lit.contains(edge.0) && lit.contains(edge.1)
            let opacity = hovered == nil ? 0.28 : (active ? 0.85 : 0.06)
            context.stroke(path, with: .color(active ? Desk.accent.opacity(opacity) : Color.white.opacity(opacity)), lineWidth: active ? 1.6 : 1)
        }
        for id in sim.ids {
            guard let point = sim.position[id] else { continue }
            let center = screen(point, size)
            guard center.x > -40, center.y > -40, center.x < size.width + 40, center.y < size.height + 40 else { continue }
            let missing = id.hasPrefix("?")
            let radius = (missing ? 3 : 4 + min(9, sqrt(CGFloat(sim.degree[id] ?? 0)) * 2.2)) * max(0.6, min(scale, 1.6))
            let dimmed = hovered != nil && !lit.contains(id)
            let colour = missing ? Color(white: 0.45) : GraphSimulation.colour(of: GraphSimulation.folder(of: id), in: folders)
            let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
            context.fill(Path(ellipseIn: rect), with: .color(colour.opacity(dimmed ? 0.18 : (missing ? 0.6 : 1))))
            if id == current { context.stroke(Path(ellipseIn: rect.insetBy(dx: -3, dy: -3)), with: .color(.white.opacity(0.85)), lineWidth: 1.5) }
            // Names show when zoomed in, for the lit dots, and for the well-linked ones.
            let showName = scale > 1.15 || lit.contains(id) || (sim.degree[id] ?? 0) >= 4 || id == current
            if showName, !dimmed {
                let name = GraphSimulation.name(of: id)
                context.draw(Text(name).font(.system(size: 11, weight: id == hovered ? .semibold : .regular)).foregroundStyle(Color.white.opacity(id == hovered ? 1 : 0.72)),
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
        let links = sim.neighbours[id]?.count ?? 0
        return VStack(alignment: .leading, spacing: 2) {
            Text(GraphSimulation.name(of: id)).font(.system(size: 13, weight: .semibold))
            Text(id.hasPrefix("?") ? t("Not written yet – linked from \(links)", "Noch nicht geschrieben – verlinkt von \(links)")
                 : (id as NSString).deletingLastPathComponent + (links == 1 ? t(" · 1 link", " · 1 Verbindung") : t(" · \(links) links", " · \(links) Verbindungen")))
                .font(.system(size: 11.5)).foregroundStyle(Desk.dim)
        }
        .padding(.horizontal, 12).padding(.vertical, 8).background(Desk.dialog.opacity(0.95), in: RoundedRectangle(cornerRadius: 10))
        .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(Desk.edge) }
        .allowsHitTesting(false)
    }

    // MARK: Interaction

    private func node(at point: CGPoint, size: CGSize) -> String? {
        var best: (String, CGFloat)?
        for id in sim.ids {
            guard let position = sim.position[id] else { continue }
            let center = screen(position, size)
            let distance = hypot(center.x - point.x, center.y - point.y)
            if distance < 14, distance < (best?.1 ?? .infinity) { best = (id, distance) }
        }
        return best?.0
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

    /// Zoom and centre so every dot is in view, at most 2.5× (a small vault is not blown up to giant dots).
    private func fit(animated: Bool) {
        let points = sim.ids.compactMap { sim.position[$0] }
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
        sim.load(ids: ids, edges: edges.filter { shown.contains($0.0) && shown.contains($0.1) })
    }
}

/// The net's physics: dots push each other away, links pull like springs, everything drifts to the middle; it calms
/// down over a few seconds and stops (no work while it rests). Positions of dots seen before are kept on a reload.
@MainActor final class GraphSimulation: ObservableObject {
    private(set) var ids = [String]()
    private(set) var edges = [(String, String)]()
    private(set) var position = [String: CGPoint]()
    private(set) var neighbours = [String: Set<String>]()
    private(set) var degree = [String: Int]()
    private var velocity = [String: CGVector]()
    private var held: String?
    /// How much it still moves; 0 rests.
    private var heat: CGFloat = 1
    @Published private(set) var moving = false
    /// Counts the steps: the drawing follows it.
    @Published private(set) var tick = 0

    func load(ids: [String], edges: [(String, String)]) {
        self.ids = ids
        self.edges = edges
        neighbours = [:]; degree = [:]
        for (a, b) in edges {
            neighbours[a, default: []].insert(b); neighbours[b, default: []].insert(a)
            degree[a, default: 0] += 1; degree[b, default: 0] += 1
        }
        // New dots start near a neighbour already placed (or on a circle), so the net grows instead of exploding.
        let radius = 40 + sqrt(CGFloat(max(ids.count, 1))) * 22
        for (index, id) in ids.enumerated() where position[id] == nil {
            if let anchor = neighbours[id]?.compactMap({ position[$0] }).first {
                position[id] = CGPoint(x: anchor.x + .random(in: -20...20), y: anchor.y + .random(in: -20...20))
            } else {
                let angle = CGFloat(index) / CGFloat(max(ids.count, 1)) * .pi * 2
                position[id] = CGPoint(x: cos(angle) * radius + .random(in: -8...8), y: sin(angle) * radius + .random(in: -8...8))
            }
        }
        let present = Set(ids)
        position = position.filter { present.contains($0.key) }
        velocity = velocity.filter { present.contains($0.key) }
        heat = max(heat, 0.6)
        moving = true
    }

    func shake() {
        for id in ids { position[id] = CGPoint(x: .random(in: -200...200), y: .random(in: -200...200)) }
        heat = 1; moving = true
    }

    func hold(_ id: String, at point: CGPoint) {
        held = id; position[id] = point; velocity[id] = .zero
        heat = max(heat, 0.3); moving = true
    }

    func release(_ id: String) { if held == id { held = nil } }

    /// One step of the physics; returns nothing, changes the positions.
    func step(still: Bool) {
        guard moving || held != nil else { return }
        let count = ids.count
        guard count > 0 else { moving = false; return }
        // With Reduce Motion: the net settles at once, without visible drifting.
        let rounds = still ? 120 : 1
        for _ in 0..<rounds {
            var force = [String: CGVector](minimumCapacity: count)
            let repel: CGFloat = 2600, spring: CGFloat = 0.035, length: CGFloat = 70, gravity: CGFloat = 0.012
            // Push apart (all pairs; for very large nets only every other pair, which is enough to keep them apart).
            let stride = count > 1500 ? 2 : 1
            for i in 0..<count {
                let a = ids[i]; guard let pa = position[a] else { continue }
                var f = CGVector(dx: -pa.x * gravity, dy: -pa.y * gravity)
                var j = (i + 1) % stride == 0 ? 0 : 1
                while j < count {
                    if j != i, let pb = position[ids[j]] {
                        var dx = pa.x - pb.x, dy = pa.y - pb.y
                        var d2 = dx * dx + dy * dy
                        if d2 < 0.01 { dx = .random(in: -1...1); dy = .random(in: -1...1); d2 = 1 }
                        if d2 < 250_000 {
                            let push = repel / d2 * CGFloat(stride)
                            let d = sqrt(d2)
                            f.dx += dx / d * push; f.dy += dy / d * push
                        }
                    }
                    j += stride
                }
                force[a] = f
            }
            for (a, b) in edges {
                guard let pa = position[a], let pb = position[b] else { continue }
                let dx = pb.x - pa.x, dy = pb.y - pa.y, d = max(sqrt(dx * dx + dy * dy), 0.1)
                let pull = (d - length) * spring
                force[a, default: .zero].dx += dx / d * pull; force[a, default: .zero].dy += dy / d * pull
                force[b, default: .zero].dx -= dx / d * pull; force[b, default: .zero].dy -= dy / d * pull
            }
            var energy: CGFloat = 0
            for id in ids where id != held {
                guard let p = position[id], let f = force[id] else { continue }
                var v = velocity[id] ?? .zero
                v.dx = (v.dx + f.dx * heat) * 0.82; v.dy = (v.dy + f.dy * heat) * 0.82
                let speed = sqrt(v.dx * v.dx + v.dy * v.dy)
                if speed > 30 { v.dx *= 30 / speed; v.dy *= 30 / speed }
                velocity[id] = v
                position[id] = CGPoint(x: p.x + v.dx, y: p.y + v.dy)
                energy += abs(v.dx) + abs(v.dy)
            }
            heat = max(0, heat - 0.004)
            if held == nil, heat <= 0.001 || energy / CGFloat(count) < 0.02 { moving = false; heat = 0; break }
        }
        tick &+= 1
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
