import CoreGraphics
import Foundation
import Testing
@testable import MochiSquad

struct BoardDocTests {
    /// No two cards on top of each other.
    private func overlaps(_ plan: BoardPlan) -> [String] {
        let frames = plan.frames.sorted { $0.key < $1.key }
        var found = [String]()
        for (i, a) in frames.enumerated() {
            for b in frames[(i + 1)...] where a.value.insetBy(dx: 4, dy: 4).intersects(b.value.insetBy(dx: 4, dy: 4)) {
                found.append(a.key + "/" + b.key)
            }
        }
        return found
    }

    @Test func everyArrangementPlacesEveryCardWithoutOverlap() {
        for json in [BoardSamples.mindmap, BoardSamples.rings, BoardSamples.flow, BoardSamples.steps, BoardSamples.dashboard] {
            let doc = BoardSamples.doc(json)
            let plan = BoardPlan.make(doc)
            #expect(Set(plan.frames.keys) == Set(doc.nodes.map(\.id)), "\(doc.title ?? "")")
            #expect(overlaps(plan).isEmpty, "\(doc.title ?? ""): \(overlaps(plan))")
        }
    }

    @Test func wideCardsStayApartInEveryArrangement() {
        // Charts (340 wide), titles and long boxes next to each other, in groups, on rings and along arrows.
        func chart(_ id: String, group: String? = nil, parent: String? = nil, ring: Int? = nil) -> BoardDoc.Node {
            var node = BoardDoc.Node(id: id, text: "Chart \(id)", group: group, parent: parent)
            node.chart = BoardDoc.Chart(type: "bar", labels: ["a", "b"], values: [1, 2])
            node.ring = ring
            return node
        }
        for arrangement in BoardDoc.Arrangement.allCases {
            var doc = BoardDoc(layout: arrangement.rawValue, center: "c", nodes: [.init(id: "c", text: "Mitte", shape: "circle")],
                               edges: [], groups: [.init(id: "g1", title: "Eins"), .init(id: "g2", title: "Zwei")])
            for i in 0..<6 {
                doc.nodes.append(chart("k\(i)", group: i.isMultiple(of: 2) ? "g1" : "g2", parent: i < 2 ? "c" : "k\(i - 2)", ring: i / 3 + 1))
                doc.nodes.append(.init(id: "t\(i)", text: String(repeating: "Wort ", count: 20), shape: "title", group: "g2", parent: "k\(i)"))
                doc.edges?.append(.init(from: i == 0 ? "c" : "k\(i - 1)", to: "k\(i)"))
            }
            let plan = BoardPlan.make(doc)
            #expect(overlaps(plan).isEmpty, "\(arrangement): \(overlaps(plan))")
            if arrangement == .columns {
                let lanes = plan.groups.values.sorted { $0.minX < $1.minX }
                #expect(lanes.count == 2 && !lanes[0].intersects(lanes[1]), "\(lanes)")
                for node in doc.nodes where node.group != nil { #expect(plan.groups[node.group!]!.contains(plan.frames[node.id]!), "\(node.id)") }
            }
        }
    }

    @Test func bigMindMapStaysApart() {
        var doc = BoardDoc(layout: "mindmap", center: "c", nodes: [.init(id: "c", text: "Mitte")])
        for branch in 0..<8 {
            doc.nodes.append(.init(id: "b\(branch)", text: "Ast \(branch) mit etwas längerem Text"))
            for twig in 0..<4 { doc.nodes.append(.init(id: "b\(branch)-\(twig)", text: "Zweig \(twig)", parent: "b\(branch)")) }
        }
        let plan = BoardPlan.make(doc)
        #expect(overlaps(plan).isEmpty, "\(overlaps(plan))")
        #expect(plan.implied.count == 40)
    }

    @Test func ringsGrowOutwardAndStepsCount() {
        let rings = BoardPlan.make(BoardSamples.doc(BoardSamples.rings))
        #expect(rings.rings.count == 3)
        #expect(rings.rings == rings.rings.sorted())
        let steps = BoardPlan.make(BoardSamples.doc(BoardSamples.steps))
        #expect(steps.numbers["1"] == 1 && steps.numbers["5"] == 5)
        #expect(steps.implied.count == 4)
    }

    @Test func flowGoesLeftToRightAlongTheArrows() {
        let plan = BoardPlan.make(BoardSamples.doc(BoardSamples.flow))
        #expect(plan.frames["a"]!.midX < plan.frames["b"]!.midX)
        #expect(plan.frames["b"]!.midX < plan.frames["c"]!.midX)
        #expect(plan.frames["d"]!.midX < plan.frames["e"]!.midX)
        #expect(plan.frames["e"]!.midX < plan.frames["f"]!.midX)
    }

    @Test func cardsPlacedByHandStay() {
        var doc = BoardSamples.doc(BoardSamples.mindmap)
        doc.nodes[3].x = 900
        doc.nodes[3].y = -400
        let plan = BoardPlan.make(doc)
        #expect(plan.frames[doc.nodes[3].id]!.origin == CGPoint(x: 900, y: -400))
    }

    @Test func looseFilesAreCleanedUp() {
        let json = #"{"layout":"Kanban","nodes":[{"id":"a","text":"A"},{"id":"a","text":"twice"},{"id":"","text":"no id"},{"id":"b","text":"B","x":1e9,"shape":"hexagon"}],"edges":[{"from":"a","to":"zz"},{"from":"a","to":"b"},{"from":"b","to":"b"}]}"#
        let doc = BoardDoc.read(Data(json.utf8))!
        #expect(doc.nodes.map(\.id) == ["a", "b"])
        #expect(doc.nodes[1].x == nil)
        #expect(doc.nodes[1].kind == .box)
        #expect(doc.edges?.count == 1)
        #expect(doc.arrangement == .columns)
        #expect(BoardDoc.read(Data("not json".utf8)) == nil)
        #expect(BoardDoc.read(Data(repeating: 32, count: BoardDoc.maxBytes + 1)) == nil)
    }

    @Test func parentLoopsStillReachTheCentre() {
        let doc = BoardDoc(layout: "mindmap", center: "c", nodes: [.init(id: "c", text: "C"), .init(id: "a", text: "A", parent: "b"), .init(id: "b", text: "B", parent: "a")])
        let plan = BoardPlan.make(doc)
        #expect(plan.frames.count == 3)
    }

    @Test func newBoardsGetTheirOwnFile() throws {
        let squad = FileManager.default.temporaryDirectory.appendingPathComponent("board-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: squad) }
        let a = try BoardDoc.create(in: squad, title: "Marketing für XY!")
        let b = try BoardDoc.create(in: squad, title: "Marketing für XY!")
        #expect(a != b)
        #expect(a.lastPathComponent.hasSuffix("-marketing-fur-xy.board.json"))
        #expect(BoardDoc.isBoard(a))
        #expect(BoardDoc.read(a)?.title == "Marketing für XY!")
        #expect(BoardDoc.all(in: squad).count == 2)
    }
}

/// Reading and writing a board's file: merging with the agent, limits, links, failures (Astra B01–B72).
@MainActor
struct BoardFileTests {
    private func squad() throws -> URL {
        let squad = FileManager.default.temporaryDirectory.appendingPathComponent("board-file-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: squad.appendingPathComponent("Whiteboards"), withIntermediateDirectories: true)
        return squad.resolvingSymlinksInPath()
    }

    private func write(_ doc: BoardDoc, to file: URL) throws { try JSONEncoder().encode(doc).write(to: file) }

    @Test func aCardTheAgentAddsSurvivesTheUsersMove() async throws {
        let root = try squad()
        defer { try? FileManager.default.removeItem(at: root) }
        let file = root.appendingPathComponent("Whiteboards/plan.board.json")
        try write(BoardDoc(title: "Plan", layout: "free", nodes: [.init(id: "a", text: "Eins", x: 0, y: 0)]), to: file)
        let model = BoardModel(file: file)
        // The agent adds a card; before the next look at the file the user drags the first one.
        try write(BoardDoc(title: "Plan", layout: "free", nodes: [.init(id: "a", text: "Eins", x: 0, y: 0), .init(id: "b", text: "Zwei", x: 300, y: 0)]), to: file)
        model.change { $0.nodes[0].x = 120 }
        await model.settle()
        let saved = try #require(BoardDoc.read(file))
        #expect(saved.nodes.map(\.id) == ["a", "b"])
        #expect(saved.nodes[0].x == 120)
        #expect(model.doc == saved)
        #expect(model.unsaved == nil)
    }

    @Test func bothSidesKeepTheirFieldsAndTheUserWinsAClash() {
        let base = BoardDoc(title: "T", nodes: [.init(id: "a", text: "A"), .init(id: "b", text: "B"), .init(id: "c", text: "C")], edges: [.init(from: "a", to: "b")])
        var mine = base, theirs = base
        mine.nodes[0].x = 50; mine.nodes[0].y = 60          // the user moves a
        mine.nodes[1].text = "Mine"                          // both change b's text
        mine.nodes.removeAll { $0.id == "c" }                // the user deletes c
        theirs.nodes[0].text = "A, longer"                   // the agent rewrites a
        theirs.nodes[1].text = "Theirs"
        theirs.nodes.append(.init(id: "d", text: "D"))       // and adds d
        theirs.edges?.append(.init(from: "b", to: "d"))
        theirs.title = "New title"
        let (doc, clashes) = BoardDoc.merge(base: base, mine: mine, theirs: theirs)
        #expect(doc.nodes.map(\.id) == ["a", "b", "d"])
        #expect(doc.nodes[0].text == "A, longer" && doc.nodes[0].x == 50 && doc.nodes[0].y == 60)
        #expect(doc.nodes[1].text == "Mine")
        #expect(clashes == 1)
        #expect(doc.title == "New title")
        #expect(doc.edges?.map(\.id) == ["a→b", "b→d"])
    }

    @Test func theMergeKnowsEveryFieldOfACard() {
        // A new field of Node must be merged field by field too (BoardDoc.merge, `field(…)`): this count says so.
        #expect(Mirror(reflecting: BoardDoc.Node(id: "a", text: "A")).children.count == 14)
    }

    /// The auditor's case: 400 cards that fit compactly but not formatted.
    @Test func aBoardStaysReadableAfterItsOwnSave() throws {
        var doc = BoardDoc(title: "Café", layout: "dashboard", nodes: (0..<400).map { .init(id: "Plan-\($0)", text: String(repeating: "都市計画", count: 95)) })
        var found = false
        for n in stride(from: 392, through: 466, by: 4) {
            for i in doc.nodes.indices { doc.nodes[i].detail = String(repeating: "地", count: n) }
            let compact = try JSONEncoder().encode(doc)
            let pretty = try { let e = JSONEncoder(); e.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]; return try e.encode(doc) }()
            if compact.count <= BoardDoc.maxBytes, pretty.count > BoardDoc.maxBytes { found = true; break }
        }
        #expect(found)
        let data = try doc.encoded()
        #expect(data.count <= BoardDoc.maxBytes)
        #expect(BoardDoc.read(data)?.nodes.count == 400)
        // Too large even compact: refused, the file keeps its last good version.
        for i in doc.nodes.indices { doc.nodes[i].detail = String(repeating: "地", count: 600) }
        #expect(throws: BoardDoc.Failure.tooLarge) { try doc.encoded() }
    }

    @Test func aChangeTooLargeForTheFileIsNotWritten() async throws {
        let root = try squad()
        defer { try? FileManager.default.removeItem(at: root) }
        let file = root.appendingPathComponent("Whiteboards/big.board.json")
        try write(BoardDoc(title: "Big", nodes: (0..<400).map { .init(id: "n\($0)", text: String(repeating: "地", count: 300)) }), to: file)
        let before = try Data(contentsOf: file)
        let model = BoardModel(file: file)
        model.change { doc in for i in doc.nodes.indices { doc.nodes[i].detail = String(repeating: "地", count: 600) } }
        await model.settle()
        #expect(model.unsaved != nil)
        #expect(try Data(contentsOf: file) == before)
        #expect(model.doc.nodes[0].detail != nil)   // the draft stays on the board
    }

    @Test func noBoardIsWrittenThroughALinkOutOfTheSquad() async throws {
        let root = try squad(), outside = try squad()
        defer { try? FileManager.default.removeItem(at: root); try? FileManager.default.removeItem(at: outside) }
        let link = root.appendingPathComponent("Whiteboards")
        try FileManager.default.removeItem(at: link)
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: outside.appendingPathComponent("Whiteboards"))
        #expect(throws: BoardDoc.Failure.outside) { try BoardDoc.create(in: root, title: "Plan") }
        #expect(try FileManager.default.contentsOfDirectory(atPath: outside.appendingPathComponent("Whiteboards").path).isEmpty)
        #expect(BoardDoc.all(in: root).isEmpty)
        // A board that already lies there (reached through the link) is neither shown nor written.
        let foreign = outside.appendingPathComponent("Whiteboards/x.board.json")
        try write(BoardDoc(title: "Fremd", nodes: [.init(id: "a", text: "A")]), to: foreign)
        let before = try Data(contentsOf: foreign)
        let model = BoardModel(file: link.appendingPathComponent("x.board.json"), root: root)
        #expect(!model.editable && model.failure == .outside)
        #expect(throws: BoardDoc.Failure.outside) {
            try BoardDoc.save(base: BoardDoc(), mine: BoardDoc(title: "Mine"), to: link.appendingPathComponent("x.board.json"), root: root)
        }
        #expect(try Data(contentsOf: foreign) == before)
    }

    @Test func aFailedWriteIsShownNotPretendedSaved() async throws {
        let root = try squad()
        defer { try? FileManager.default.removeItem(at: root) }
        let folder = root.appendingPathComponent("Whiteboards"), file = folder.appendingPathComponent("plan.board.json")
        try write(BoardDoc(title: "Café", nodes: [.init(id: "a", text: "A")]), to: file)
        // The folder renamed while the board is open.
        let model = BoardModel(file: file)
        try FileManager.default.moveItem(at: folder, to: root.appendingPathComponent("Moved"))
        model.change { $0.title = "Neuer Titel" }
        await model.settle()
        #expect(model.unsaved != nil)
        #expect(model.missing)
        #expect(model.doc.title == "Neuer Titel")
        #expect(BoardDoc.read(root.appendingPathComponent("Moved/plan.board.json"))?.title == "Café")
        // A folder that cannot be written.
        try FileManager.default.moveItem(at: root.appendingPathComponent("Moved"), to: folder)
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: folder.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: folder.path) }
        let locked = BoardModel(file: file)
        locked.change { $0.title = "Nach der Änderung" }
        await locked.settle()
        #expect(locked.unsaved != nil)
        #expect(BoardDoc.read(file)?.title == "Café")
        // Writable again: "Try again" saves the draft.
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: folder.path)
        locked.save()
        await locked.settle()
        #expect(locked.unsaved == nil)
        #expect(BoardDoc.read(file)?.title == "Nach der Änderung")
    }

    @Test func aDamagedBoardOpensReadOnlyAndIsNeverWrittenOver() async throws {
        let root = try squad()
        defer { try? FileManager.default.removeItem(at: root) }
        let file = root.appendingPathComponent("Whiteboards/half.board.json")
        try Data(#"{"title":"Plan","nodes":[{"id":"a","te"#.utf8).write(to: file)
        let before = try Data(contentsOf: file)
        let model = BoardModel(file: file)
        #expect(model.unreadable && !model.editable && !model.missing)
        #expect(model.failure == .unreadable)
        model.change { $0.nodes.append(.init(id: "n", text: "Neu")) }
        await model.settle()
        #expect(model.doc.nodes.isEmpty)
        #expect(try Data(contentsOf: file) == before)
        // The agent finishes writing: the board comes back and can be changed again.
        try write(BoardDoc(title: "Plan", nodes: [.init(id: "a", text: "A")]), to: file)
        model.poll()
        #expect(model.editable && !model.unreadable && model.doc.nodes.count == 1)
    }

    @Test func theSizeLimitComesBeforeReadingAndFailuresStayApart() throws {
        let root = try squad()
        defer { try? FileManager.default.removeItem(at: root) }
        let file = root.appendingPathComponent("Whiteboards/x.board.json")
        #expect(BoardDoc.load(file) == .failure(.missing))
        try Data(repeating: 32, count: BoardDoc.maxBytes + 1).write(to: file)
        #expect(BoardDoc.load(file) == .failure(.tooLarge))
        try Data("not json".utf8).write(to: file)
        #expect(BoardDoc.load(file) == .failure(.unreadable))
        try Data(#"{"nodes":[]}"#.utf8).write(to: file)
        #expect(BoardDoc.load(file) == .success(BoardDoc()))
        // A link in place of the file is not followed.
        let link = root.appendingPathComponent("Whiteboards/link.board.json")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: file)
        #expect(BoardDoc.load(link) == .failure(.unreadable))
    }

    @Test func droppingACardDoesNotWriteOnTheMainThread() async throws {
        let root = try squad()
        defer { try? FileManager.default.removeItem(at: root) }
        let file = root.appendingPathComponent("Whiteboards/full.board.json")
        try write(BoardDoc(layout: "free", nodes: (0..<400).map { .init(id: "n\($0)", text: "Karte \($0)", x: Double($0 % 20) * 230, y: Double($0 / 20) * 120) }), to: file)
        let before = try Data(contentsOf: file)
        let model = BoardModel(file: file)
        BoardModel.writer.suspend()
        let started = Date()
        model.change { $0.nodes[0].x = 5000 }
        let took = Date().timeIntervalSince(started)
        // Drawn at once, written later.
        #expect(model.doc.nodes[0].x == 5000)
        #expect(try Data(contentsOf: file) == before)
        BoardModel.writer.resume()
        await model.settle()
        #expect(BoardDoc.read(file)?.nodes[0].x == 5000)
        print("Board drop with 400 cards, main thread: \(Int(took * 1000)) ms")
    }

    @Test func theCoordinatorsBoardGoesToTheSquadItNames() {
        let a = URL(fileURLWithPath: "/tmp/A", isDirectory: true), b = URL(fileURLWithPath: "/tmp/B", isDirectory: true)
        #expect(SessionManager.boardSquad("/tmp/B", own: "/tmp/A", projects: [a, b]) == b)
        #expect(SessionManager.boardSquad(nil, own: "/tmp/A", projects: [a, b]) == a)
        // A squad renamed meanwhile: refused, not the coordinator's own squad instead.
        #expect(SessionManager.boardSquad("/tmp/B-old", own: "/tmp/A", projects: [a, b]) == nil)
    }

    @Test func aBoardOfAnotherSquadOpensBesideThatSquadsChat() async throws {
        let a = URL(fileURLWithPath: "/tmp/A", isDirectory: true), b = URL(fileURLWithPath: "/tmp/B", isDirectory: true)
        let nav = Navigation()
        nav.project = a
        let file = b.appendingPathComponent("Whiteboards/x.board.json")
        WhiteboardMode.show(BoardRequest(file: file, project: b), nav: nav, settle: 0.05)
        #expect(nav.project == b)
        // The window closes the old squad's board when the squad changes; the new board follows after that.
        nav.board = nil
        try await Task.sleep(for: .milliseconds(300))
        #expect(nav.board?.file == file)
        // Same squad: at once.
        let other = b.appendingPathComponent("Whiteboards/y.board.json")
        WhiteboardMode.show(BoardRequest(file: other, project: b), nav: nav)
        #expect(nav.board?.file == other)
        #expect(WhiteboardMode.squad(of: file, in: [a, b]) == b)
    }

    @Test func largeBoardsFitAndExportWithinLimits() {
        // The auditor's flow of 400 cards: about 115,920 points wide.
        let camera = BoardCamera()
        camera.size = CGSize(width: 900, height: 700)
        let board = CGRect(x: 0, y: -400, width: 115_920, height: 800)
        camera.fit(board, animated: false)
        let left = board.minX * camera.scale + camera.pan.width, right = board.maxX * camera.scale + camera.pan.width
        #expect(left >= 0 && right <= 900)
        // Zooming out by hand may follow that far, zooming in comes back up.
        camera.zoom(by: 0.5, at: .zero)
        #expect(camera.scale > 0)
        camera.zoom(by: 1000, at: .zero)
        #expect(camera.scale == BoardCamera.range.upperBound)
        // Pictures: 2× while small, never more than the limit in pixels or per side.
        #expect(BoardCanvas.pictureScale(for: CGSize(width: 1200, height: 800)) == 2)
        for size in [CGSize(width: 24_461, height: 24_315), CGSize(width: 116_040, height: 1_000), CGSize(width: 9_000, height: 9_000)] {
            let scale = BoardCanvas.pictureScale(for: size)
            #expect(size.width * size.height * scale * scale <= BoardCanvas.maxPicturePixels * 1.0001)
            #expect(max(size.width, size.height) * scale <= BoardCanvas.maxPictureSide + 0.5)
        }
        #expect(BoardMotion.animation(.default, still: true) == nil)
        #expect(BoardMotion.animation(.default, still: false) != nil)
    }

    @Test func theKeyboardReachesEveryCard() {
        var plan = BoardPlan()
        plan.frames = ["a": CGRect(x: 0, y: 0, width: 100, height: 50), "b": CGRect(x: 200, y: 0, width: 100, height: 50),
                       "c": CGRect(x: 0, y: 150, width: 100, height: 50), "d": CGRect(x: 200, y: 160, width: 100, height: 50)]
        #expect(plan.neighbour(of: nil, toward: .right) == "a")
        #expect(plan.neighbour(of: "a", toward: .right) == "b")
        #expect(plan.neighbour(of: "a", toward: .down) == "c")
        #expect(plan.neighbour(of: "b", toward: .down) == "d")
        #expect(plan.neighbour(of: "d", toward: .left) == "c")
        #expect(plan.neighbour(of: "a", toward: .left) == "a")   // nothing there: stays
        // Every card can be reached from the first.
        var reached: Set<String> = ["a"], queue = ["a"]
        while let next = queue.popLast() {
            for direction in [BoardPlan.Direction.up, .down, .left, .right] {
                if let found = plan.neighbour(of: next, toward: direction), reached.insert(found).inserted { queue.append(found) }
            }
        }
        #expect(reached == Set(plan.frames.keys))
    }
}
