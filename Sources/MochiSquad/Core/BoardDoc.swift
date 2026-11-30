import CoreGraphics
import Foundation

/// A whiteboard the agent draws on while the user talks: a JSON file `<squad>/Whiteboards/<name>.board.json`.
/// The agent writes what should be on it (cards, connections, groups, charts) and how it should be arranged; the app
/// arranges and draws it live. Positions are optional: a card the user dragged keeps its place (`x`, `y`).
/// Everything is read leniently: unknown words fall back to sensible defaults, so a slightly wrong file still shows.
struct BoardDoc: Codable, Equatable {
    var title: String?
    /// How the cards are arranged: see `Arrangement`.
    var layout: String?
    /// The card in the middle (mind map, rings).
    var center: String?
    var nodes: [Node] = []
    var edges: [Edge]?
    var groups: [Group]?

    struct Node: Codable, Equatable, Identifiable {
        var id: String
        var text: String
        /// A second, smaller line.
        var detail: String?
        /// box, sticky, circle, diamond, pill, metric, chart, title
        var shape: String?
        /// yellow, orange, red, pink, purple, blue, teal, green, gray or #RRGGBB
        var color: String?
        var group: String?
        /// The card it hangs from (mind map, rings).
        var parent: String?
        /// Ring number around the centre (rings): 1 is the innermost.
        var ring: Int?
        /// A big number on a metric card ("12.400"), and how it changed ("+12 %").
        var value: String?
        var trend: String?
        var chart: Chart?
        /// One emoji in front of the text.
        var icon: String?
        /// Where the user (or the agent) put it; then the arrangement leaves it there.
        var x: Double?
        var y: Double?

        init(id: String, text: String, shape: String? = nil, color: String? = nil, group: String? = nil, parent: String? = nil,
             x: Double? = nil, y: Double? = nil) {
            self.id = id; self.text = text; self.shape = shape; self.color = color; self.group = group; self.parent = parent
            self.x = x; self.y = y
        }

        var kind: Shape { Shape(rawValue: shape?.lowercased() ?? "") ?? (chart != nil ? .chart : value != nil ? .metric : .box) }
    }

    struct Chart: Codable, Equatable {
        /// bar, line, area, pie
        var type: String?
        var labels: [String] = []
        var values: [Double] = []
        var unit: String?

        var kind: ChartKind { ChartKind(rawValue: type?.lowercased() ?? "") ?? .bar }
    }

    struct Edge: Codable, Equatable, Identifiable {
        var from: String
        var to: String
        var label: String?
        var dashed: Bool?
        var id: String { from + "→" + to }
    }

    struct Group: Codable, Equatable, Identifiable {
        var id: String
        var title: String?
        var color: String?
    }

    enum Shape: String, CaseIterable { case box, sticky, circle, diamond, pill, metric, chart, title }
    enum ChartKind: String { case bar, line, area, pie }
    enum Arrangement: String, CaseIterable {
        case mindmap, rings, flow, steps, columns, dashboard, free
        /// Older or looser words for the same.
        init(word: String?) {
            switch word?.lowercased() ?? "" {
            case "mindmap", "mind-map", "mind_map", "tree", "radial": self = .mindmap
            case "rings", "ring", "circles", "onion", "target": self = .rings
            case "flow", "flowchart", "process", "diagram": self = .flow
            case "steps", "plan", "timeline", "roadmap", "sequence": self = .steps
            case "columns", "kanban", "board", "lanes": self = .columns
            case "dashboard", "grid", "cards": self = .dashboard
            case "free", "canvas", "manual": self = .free
            default: self = .mindmap
            }
        }
    }

    var arrangement: Arrangement { Arrangement(word: layout) }

    // MARK: Reading and writing

    static let suffix = ".board.json"
    static let maxBytes = 1_000_000
    static let maxNodes = 400

    static func isBoard(_ file: URL) -> Bool { file.lastPathComponent.lowercased().hasSuffix(suffix) }

    /// The file's board, cleaned up: ids unique, texts not endless, connections only between cards that exist.
    static func read(_ data: Data) -> BoardDoc? {
        guard data.count <= maxBytes, var doc = try? JSONDecoder().decode(BoardDoc.self, from: data) else { return nil }
        doc.clean()
        return doc
    }

    static func read(_ file: URL) -> BoardDoc? {
        guard let data = try? Data(contentsOf: file) else { return nil }
        return read(data)
    }

    func data() -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return (try? encoder.encode(self)) ?? Data("{}".utf8)
    }

    mutating func clean() {
        var seen = Set<String>()
        nodes = Array(nodes.prefix(Self.maxNodes)).compactMap { node in
            var node = node
            node.id = String(node.id.trimmingCharacters(in: .whitespaces).prefix(80))
            guard !node.id.isEmpty, seen.insert(node.id).inserted else { return nil }
            node.text = String(node.text.prefix(400))
            node.detail = node.detail.map { String($0.prefix(600)) }
            node.icon = node.icon.map { String($0.prefix(2)) }
            if let x = node.x, !x.isFinite || abs(x) > 100_000 { node.x = nil }
            if let y = node.y, !y.isFinite || abs(y) > 100_000 { node.y = nil }
            if var chart = node.chart {
                let count = min(chart.values.count, 40)
                chart.values = Array(chart.values.prefix(count)).map { $0.isFinite ? $0 : 0 }
                chart.labels = Array(chart.labels.prefix(count)).map { String($0.prefix(30)) }
                while chart.labels.count < chart.values.count { chart.labels.append("") }
                node.chart = chart
            }
            return node
        }
        edges = edges?.filter { seen.contains($0.from) && seen.contains($0.to) && $0.from != $0.to }.prefix(800).map { $0 }
        title = title.map { String($0.prefix(120)) }
    }

    /// A new, empty board in the squad's folder "Whiteboards", named after its title and the day.
    static func create(in project: URL, title: String, now: Date = Date()) throws -> URL {
        let folder = project.appendingPathComponent("Whiteboards", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let day = ISO8601DateFormatter.string(from: now, timeZone: .current, formatOptions: [.withFullDate])
        let slug = title.lowercased().folding(options: .diacriticInsensitive, locale: nil)
            .replacingOccurrences(of: "[^a-z0-9]+", with: "-", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet(charactersIn: "-")).prefix(40)
        let base = day + (slug.isEmpty ? "" : "-" + slug)
        var file = folder.appendingPathComponent(base + suffix), counter = 2
        while FileManager.default.fileExists(atPath: file.path) {
            file = folder.appendingPathComponent(base + "-\(counter)" + suffix)
            counter += 1
        }
        try BoardDoc(title: title, layout: Arrangement.mindmap.rawValue).data().write(to: file, options: .atomic)
        return file
    }

    /// The squad's boards, newest first.
    static func all(in project: URL) -> [URL] {
        let folder = project.appendingPathComponent("Whiteboards", isDirectory: true)
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
        func changed(_ file: URL) -> Date { (try? file.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? .distantPast }
        return files.filter(isBoard).sorted { changed($0) > changed($1) }
    }
}

// MARK: - Arranging

/// Where every card goes. Pure geometry, so it is tested without drawing anything.
struct BoardPlan: Equatable {
    var frames: [String: CGRect] = [:]
    /// Circles drawn behind the cards (rings), around the origin.
    var rings: [CGFloat] = []
    /// Lines the arrangement itself implies (mind map branches, the order of steps), besides the board's own.
    var implied: [BoardDoc.Edge] = []
    /// Frames of the groups, with room for their title.
    var groups: [String: CGRect] = [:]
    /// Step numbers (steps).
    var numbers: [String: Int] = [:]

    var bounds: CGRect {
        let all = Array(frames.values) + Array(groups.values) + rings.map { CGRect(x: -$0, y: -$0, width: 2 * $0, height: 2 * $0) }
        guard let first = all.first else { return CGRect(x: -200, y: -150, width: 400, height: 300) }
        return all.dropFirst().reduce(first) { $0.union($1) }
    }

    /// The size a card needs for its text and kind.
    static func size(of node: BoardDoc.Node, central: Bool = false) -> CGSize {
        let chars = Double(node.text.count) + Double(node.detail?.count ?? 0) * 0.8
        switch node.kind {
        case .title: return CGSize(width: max(320, min(760, chars * 17 + 20)), height: 64)
        case .chart: return CGSize(width: 340, height: 230)
        case .metric: return CGSize(width: 210, height: 118)
        case .circle:
            // Room for the longest word on one line.
            let longest = Double(node.text.split(whereSeparator: { $0 == " " || $0 == "\n" }).map(\.count).max() ?? 1)
            let side = central ? min(300, max(190, longest * 11 + 70)) : max(120, min(220, max(70 + chars * 2.2, longest * 9 + 60)))
            return CGSize(width: side, height: side)
        case .diamond: return CGSize(width: 170, height: 120)
        case .pill: return CGSize(width: max(130, min(260, 40 + chars * 7.5)), height: 46)
        case .sticky:
            return CGSize(width: 180, height: max(150, min(260, 70 + ceil(chars / 18) * 19)))
        case .box:
            let width = central ? 240.0 : 210.0
            return CGSize(width: width, height: max(64, min(260, 36 + ceil(chars / (width / 8.4)) * 19)))
        }
    }

    static func make(_ doc: BoardDoc) -> BoardPlan {
        var plan = BoardPlan()
        let nodes = doc.nodes
        guard !nodes.isEmpty else { return plan }
        let ids = Set(nodes.map(\.id))
        let center = doc.center.flatMap { ids.contains($0) ? $0 : nil }
            ?? nodes.first(where: { $0.parent == nil || !ids.contains($0.parent!) })?.id ?? nodes[0].id
        func size(_ node: BoardDoc.Node) -> CGSize { Self.size(of: node, central: node.id == center && [.mindmap, .rings].contains(doc.arrangement)) }
        // Collected apart from the plan, which the arrangements also get to write into.
        var placed = [String: CGRect]()
        func put(_ node: BoardDoc.Node, at point: CGPoint) {
            let s = size(node)
            placed[node.id] = CGRect(x: point.x - s.width / 2, y: point.y - s.height / 2, width: s.width, height: s.height)
        }

        switch doc.arrangement {
        case .mindmap: mindmap(doc, center: center, put: put, plan: &plan)
        case .rings: rings(doc, center: center, put: put, plan: &plan)
        case .flow: flow(doc, put: put)
        case .steps: steps(doc, put: put, plan: &plan)
        case .columns: columns(doc, size: size, plan: &plan)
        case .dashboard: dashboard(doc, size: size, plan: &plan)
        case .free: dashboard(BoardDoc(nodes: nodes.filter { $0.x == nil || $0.y == nil }), size: size, plan: &plan)
        }
        plan.frames.merge(placed) { _, new in new }
        // Steps: one height for all boxes, so the row reads as one.
        if doc.arrangement == .steps {
            let boxes = nodes.filter { $0.kind == .box }.compactMap { plan.frames[$0.id] }
            let tallest = boxes.map(\.height).max() ?? 0
            for node in nodes where node.kind == .box {
                if let frame = plan.frames[node.id] { plan.frames[node.id] = frame.insetBy(dx: 0, dy: (frame.height - tallest) / 2) }
            }
        }

        // What was placed by hand stays where it was put (top left corner).
        for node in nodes {
            if let x = node.x, let y = node.y {
                let s = size(node)
                plan.frames[node.id] = CGRect(x: x, y: y, width: s.width, height: s.height)
            }
        }
        // Groups around their cards (columns draw their own).
        if doc.arrangement != .columns {
            for group in doc.groups ?? [] {
                let members = nodes.filter { $0.group == group.id }.compactMap { plan.frames[$0.id] }
                guard let first = members.first else { continue }
                let box = members.dropFirst().reduce(first) { $0.union($1) }
                plan.groups[group.id] = CGRect(x: box.minX - 24, y: box.minY - 50, width: box.width + 48, height: box.height + 74)
            }
        }
        return plan
    }

    /// Children by parent; cards without a known parent hang from the centre.
    private static func tree(_ doc: BoardDoc, center: String) -> [String: [String]] {
        let ids = Set(doc.nodes.map(\.id))
        var children = [String: [String]]()
        for node in doc.nodes where node.id != center {
            let parent = node.parent.flatMap { ids.contains($0) && $0 != node.id ? $0 : nil } ?? center
            children[parent, default: []].append(node.id)
        }
        // A loop of parents (a → b → a) would never reach the centre: those hang from the centre directly.
        var reached = Set([center]), queue = [center]
        while let next = queue.popLast() {
            for child in children[next] ?? [] where reached.insert(child).inserted { queue.append(child) }
        }
        for node in doc.nodes where !reached.contains(node.id) {
            for key in children.keys { children[key]?.removeAll { $0 == node.id } }
            children[center, default: []].append(node.id)
            reached.insert(node.id)
        }
        return children
    }

    /// Branches to the right and to the left of the centre, balanced; every twig in its own row, a parent in the
    /// middle of its twigs (like XMind or Miro). Nothing can overlap, however big the map grows.
    private static func mindmap(_ doc: BoardDoc, center: String, put: (BoardDoc.Node, CGPoint) -> Void, plan: inout BoardPlan) {
        let byID = Dictionary(doc.nodes.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let children = tree(doc, center: center)
        func leaves(_ id: String) -> Int { (children[id] ?? []).isEmpty ? 1 : (children[id] ?? []).map(leaves).reduce(0, +) }
        func height(_ id: String) -> Double {
            let own = (byID[id].map { size(of: $0).height } ?? 60) + 22
            let below = (children[id] ?? []).map(height).reduce(0, +)
            return max(own, below)
        }
        if let root = byID[center] { put(root, .zero) }
        let rootHalf = byID[center].map { size(of: $0, central: true).width / 2 } ?? 110
        var right = [String](), left = [String](), weightRight = 0, weightLeft = 0
        for id in children[center] ?? [] {
            if weightRight <= weightLeft { right.append(id); weightRight += leaves(id) } else { left.append(id); weightLeft += leaves(id) }
        }
        func place(_ id: String, depth: Int, top: Double, sign: Double) {
            let h = height(id)
            let x = sign * (rootHalf + 150 + Double(depth - 1) * 280)
            if let node = byID[id] { put(node, CGPoint(x: x, y: top + h / 2)) }
            let kids = children[id] ?? []
            var y = top + (h - kids.map(height).reduce(0, +)) / 2
            for child in kids {
                place(child, depth: depth + 1, top: y, sign: sign)
                plan.implied.append(.init(from: id, to: child))
                y += height(child)
            }
        }
        for (side, sign) in [(right, 1.0), (left, -1.0)] {
            var y = -side.map(height).reduce(0, +) / 2
            for id in side {
                place(id, depth: 1, top: y, sign: sign)
                plan.implied.append(.init(from: center, to: id))
                y += height(id)
            }
        }
    }

    private static func rings(_ doc: BoardDoc, center: String, put: (BoardDoc.Node, CGPoint) -> Void, plan: inout BoardPlan) {
        let byID = Dictionary(doc.nodes.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let children = tree(doc, center: center)
        var depth = [center: 0], queue = [center]
        while !queue.isEmpty {
            let next = queue.removeFirst()
            for child in children[next] ?? [] { depth[child] = (depth[next] ?? 0) + 1; queue.append(child) }
        }
        var rings = [Int: [String]]()
        for node in doc.nodes where node.id != center {
            rings[max(1, node.ring ?? depth[node.id] ?? 1), default: []].append(node.id)
        }
        if let root = byID[center] { put(root, .zero) }
        var radius = (byID[center].map { size(of: $0, central: true).width / 2 } ?? 95) + 20
        for (index, ring) in rings.keys.sorted().enumerated() {
            let members = rings[ring] ?? []
            // Far enough out that the cards on this ring have room side by side.
            radius = max(radius + (index == 0 ? 95 : 130), Double(members.count) * 190 / (2 * .pi))
            plan.rings.append(radius)
            let offset = ring.isMultiple(of: 2) ? Double.pi / Double(max(1, members.count)) : 0
            for (index, id) in members.enumerated() {
                let angle = -Double.pi / 2 + offset + 2 * Double.pi * Double(index) / Double(max(1, members.count))
                if let node = byID[id] { put(node, CGPoint(x: cos(angle) * radius, y: sin(angle) * radius)) }
            }
        }
    }

    private static func flow(_ doc: BoardDoc, put: (BoardDoc.Node, CGPoint) -> Void) {
        let edges = doc.edges ?? []
        var rank = [String: Int]()
        for node in doc.nodes { rank[node.id] = 0 }
        if edges.isEmpty {
            for (index, node) in doc.nodes.enumerated() { rank[node.id] = index }
        } else {
            // Longest path from the start; a loop stops growing after as many rounds as there are cards.
            for _ in 0..<doc.nodes.count {
                var changed = false
                for edge in edges where (rank[edge.to] ?? 0) < (rank[edge.from] ?? 0) + 1 && (rank[edge.from] ?? 0) + 1 < doc.nodes.count {
                    rank[edge.to] = (rank[edge.from] ?? 0) + 1
                    changed = true
                }
                if !changed { break }
            }
        }
        var columns = [Int: [BoardDoc.Node]]()
        for node in doc.nodes { columns[rank[node.id] ?? 0, default: []].append(node) }
        for (column, members) in columns {
            let heights = members.map { size(of: $0).height + 50 }
            var y = -heights.reduce(0, +) / 2
            for (index, node) in members.enumerated() {
                put(node, CGPoint(x: Double(column) * 290, y: y + heights[index] / 2))
                y += heights[index]
            }
        }
    }

    private static func steps(_ doc: BoardDoc, put: (BoardDoc.Node, CGPoint) -> Void, plan: inout BoardPlan) {
        let perRow = doc.nodes.count <= 5 ? max(1, doc.nodes.count) : 4
        for (index, node) in doc.nodes.enumerated() {
            let row = index / perRow, column = index % perRow
            put(node, CGPoint(x: Double(column) * 270, y: Double(row) * 230))
            plan.numbers[node.id] = index + 1
            if index > 0 { plan.implied.append(.init(from: doc.nodes[index - 1].id, to: node.id)) }
        }
    }

    private static func columns(_ doc: BoardDoc, size: (BoardDoc.Node) -> CGSize, plan: inout BoardPlan) {
        var lanes = (doc.groups ?? []).map(\.id)
        for node in doc.nodes where !lanes.contains(node.group ?? "") { if !lanes.contains("") { lanes.append("") } }
        for (index, lane) in lanes.enumerated() {
            let x = Double(index) * 250
            var y = 0.0
            for node in doc.nodes where (node.group ?? "") == lane || (lane.isEmpty && !(doc.groups ?? []).contains { $0.id == node.group }) {
                let s = size(node)
                plan.frames[node.id] = CGRect(x: x + (220 - s.width) / 2, y: y, width: s.width, height: s.height)
                y += s.height + 16
            }
            if !lane.isEmpty { plan.groups[lane] = CGRect(x: x - 14, y: -58, width: 248, height: max(200, y + 72)) }
        }
    }

    /// Cards in rows, wide ones (charts) taking their room; also the fallback for anything without a place.
    private static func dashboard(_ doc: BoardDoc, size: (BoardDoc.Node) -> CGSize, plan: inout BoardPlan) {
        let width = 1100.0
        var x = 0.0, y = 0.0, rowHeight = 0.0
        // Titles first, each on its own row.
        for node in doc.nodes.sorted(by: { ($0.kind == .title ? 0 : 1) < ($1.kind == .title ? 0 : 1) }) {
            let s = size(node)
            if node.kind == .title || x + s.width > width, x > 0 { x = 0; y += rowHeight + 22; rowHeight = 0 }
            plan.frames[node.id] = CGRect(x: x, y: y, width: s.width, height: s.height)
            rowHeight = max(rowHeight, s.height)
            x += s.width + 22
            if node.kind == .title { x = width + 1 }
        }
    }
}
