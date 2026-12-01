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

    /// Any folder on the way from the squad to the board is checked, not only "Whiteboards" (Astra B05).
    @Test func aLinkedSubfolderOnTheWayIsRefused() throws {
        let root = try squad(), outside = try squad()
        defer { try? FileManager.default.removeItem(at: root); try? FileManager.default.removeItem(at: outside) }
        let target = outside.appendingPathComponent("Whiteboards")
        try write(BoardDoc(title: "Fremd", nodes: [.init(id: "a", text: "A")]), to: target.appendingPathComponent("x.board.json"))
        let before = try Data(contentsOf: target.appendingPathComponent("x.board.json"))
        try FileManager.default.createDirectory(at: root.appendingPathComponent("Docs"), withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(at: root.appendingPathComponent("Docs/Boards"), withDestinationURL: target)
        let file = root.appendingPathComponent("Docs/Boards/x.board.json")
        #expect(BoardDoc.load(file, root: root) == .failure(.outside))
        #expect(throws: BoardDoc.Failure.outside) { try BoardDoc.save(base: BoardDoc(), mine: BoardDoc(title: "Mine"), to: file, root: root) }
        #expect(try Data(contentsOf: target.appendingPathComponent("x.board.json")) == before)
        // A path that leaves the squad by "..", or lies elsewhere, is not even walked.
        #expect(BoardDoc.load(root.appendingPathComponent("../\(outside.lastPathComponent)/Whiteboards/x.board.json"), root: root) == .failure(.outside))
        #expect(BoardDoc.load(target.appendingPathComponent("x.board.json"), root: root) == .failure(.outside))
        // A board created and listed normally still works.
        let made = try BoardDoc.create(in: root, title: "Plan")
        #expect(BoardDoc.all(in: root) == [made])
        #expect(BoardDoc.read(made, root: root)?.title == "Plan")
        #expect(try BoardDoc.create(in: root, title: "Plan").lastPathComponent.hasSuffix("-plan-2.board.json"))
    }

    /// The race: the folder is checked, then swapped for a link before the write lands. The held folder and the
    /// identity check before the rename keep the write from ever reaching the link's target (Astra B05).
    @Test func aFolderSwappedForALinkBeforeTheRenameIsNotWrittenThrough() throws {
        for keepInside in [false, true] {
            let root = try squad(), outside = try squad()
            defer { try? FileManager.default.removeItem(at: root); try? FileManager.default.removeItem(at: outside) }
            let folder = root.appendingPathComponent("Whiteboards"), name = "swap-\(UUID().uuidString).board.json"
            let file = folder.appendingPathComponent(name), target = outside.appendingPathComponent("Whiteboards")
            let base = BoardDoc(title: "Plan", layout: "free", nodes: [.init(id: "a", text: "A", x: 0, y: 0)])
            try write(base, to: file)
            let before = try Data(contentsOf: file)
            // The old folder goes out of the squad (or aside within it), a link to elsewhere takes its place.
            let aside = keepInside ? root.appendingPathComponent("Aside") : outside.appendingPathComponent("Moved")
            BoardDoc.Folder.beforeRename.withLock { $0[name] = {
                try? FileManager.default.moveItem(at: folder, to: aside)
                try? FileManager.default.createSymbolicLink(at: folder, withDestinationURL: target)
            } }
            defer { BoardDoc.Folder.beforeRename.withLock { $0[name] = nil } }
            var mine = base
            mine.title = "Mine"
            #expect(throws: BoardDoc.Failure.outside) { try BoardDoc.save(base: base, mine: mine, to: file, root: root) }
            // Nothing new anywhere: the link's target stays empty, the moved folder holds only the old file, unchanged.
            #expect(try FileManager.default.contentsOfDirectory(atPath: target.path).isEmpty)
            #expect(try FileManager.default.contentsOfDirectory(atPath: aside.path) == [name])
            #expect(try Data(contentsOf: aside.appendingPathComponent(name)) == before)
            // A new board is not created through the link either.
            #expect(throws: BoardDoc.Failure.outside) { try BoardDoc.create(in: root, title: "Neu") }
            #expect(try FileManager.default.contentsOfDirectory(atPath: target.path).isEmpty)
        }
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
        print("Board change with 400 cards, main thread: \(Int(took * 1000)) ms")
    }

    /// Letting go of a card on a full board: the main thread only moves that card; arrangement, encoding and writing
    /// happen elsewhere (Astra B72, budget 33 ms). Median of several drops, so a busy machine does not decide it.
    @Test func droppingACardOnAFullBoardStaysWithinAFrame() async throws {
        let root = try squad()
        defer { try? FileManager.default.removeItem(at: root) }
        let file = root.appendingPathComponent("Whiteboards/full.board.json")
        // 400 cards, half of them still placed by the arrangement, in groups: the expensive case for a full plan.
        let nodes: [BoardDoc.Node] = (0..<400).map { i in
            .init(id: "n\(i)", text: "Karte \(i) mit etwas mehr Text", group: "g\(i % 8)",
                  x: i.isMultiple(of: 2) ? Double(i % 20) * 230 : nil, y: i.isMultiple(of: 2) ? Double(i / 20) * 120 : nil)
        }
        try write(BoardDoc(layout: "free", nodes: nodes, groups: (0..<8).map { .init(id: "g\($0)", title: "Gruppe \($0)") }), to: file)
        let model = BoardModel(file: file)
        var times = [Double]()
        for run in 0..<9 {
            let id = "n\(run * 41 + 1)"   // an odd card: dropping it takes it out of the arrangement
            let started = DispatchTime.now().uptimeNanoseconds
            model.move(id, to: CGPoint(x: 6000 + Double(run) * 10, y: 3000.04))
            times.append(Double(DispatchTime.now().uptimeNanoseconds - started) / 1e6)
            // Drawn at once where it was dropped.
            #expect(model.doc.nodes.first { $0.id == id }?.x == 6000 + Double(run) * 10)
            #expect(model.plan.frames[id]?.origin == CGPoint(x: 6000 + Double(run) * 10, y: 3000))
        }
        let median = times.sorted()[times.count / 2]
        print("Board drop with 400 cards, main thread: median \(String(format: "%.2f", median)) ms, all \(times.map { String(format: "%.1f", $0) })")
        #expect(median < 33)
        // Written and fully arranged afterwards, with the last position.
        await model.settle()
        await model.settle()
        let saved = try #require(BoardDoc.read(file))
        #expect(saved.nodes.first { $0.id == "n329" }?.x == 6080)
        #expect(model.unsaved == nil)
        #expect(model.plan == BoardPlan.make(model.doc))
    }

    @Test func aStalePlanNeverOverwritesANewerChange() async throws {
        let root = try squad()
        defer { try? FileManager.default.removeItem(at: root) }
        let file = root.appendingPathComponent("Whiteboards/plan.board.json")
        try write(BoardDoc(layout: "free", nodes: [.init(id: "a", text: "A"), .init(id: "b", text: "B")]), to: file)
        let model = BoardModel(file: file)
        BoardModel.planner.suspend()
        model.move("a", to: CGPoint(x: 500, y: 500))
        // A change right after the drop, arranged at once: the drop's plan (made earlier) must not replace it.
        model.change { $0.nodes.append(.init(id: "c", text: "C")) }
        BoardModel.planner.resume()
        await model.settle()
        #expect(model.plan.frames["c"] != nil)
        #expect(model.plan.frames["a"]?.origin == CGPoint(x: 500, y: 500))
        #expect(BoardDoc.read(file)?.nodes.map(\.id) == ["a", "b", "c"])
    }

    @Test func theCoordinatorsBoardGoesToTheSquadItNames() {
        let a = URL(fileURLWithPath: "/tmp/A", isDirectory: true), b = URL(fileURLWithPath: "/tmp/B", isDirectory: true)
        #expect(SessionManager.boardSquad("/tmp/B", own: "/tmp/A", projects: [a, b]) == b)
        #expect(SessionManager.boardSquad(nil, own: "/tmp/A", projects: [a, b]) == a)
        // A squad renamed meanwhile: refused, not the coordinator's own squad instead.
        #expect(SessionManager.boardSquad("/tmp/B-old", own: "/tmp/A", projects: [a, b]) == nil)
    }

    @Test func aBoardOfAnotherSquadOpensBesideThatSquadsChat() {
        let a = URL(fileURLWithPath: "/tmp/A", isDirectory: true), b = URL(fileURLWithPath: "/tmp/B", isDirectory: true)
        let nav = Navigation(), chatA = UUID(), chatB = UUID()
        nav.project = a
        nav.selection = .agent(chatA)
        let file = b.appendingPathComponent("Whiteboards/x.board.json")
        // Squad, its coordinator's chat and the board change in one step: never B's board beside A's chat.
        WhiteboardMode.show(BoardRequest(file: file, project: b), nav: nav, chat: chatB)
        #expect(nav.project == b && nav.selection == .agent(chatB) && nav.board?.file == file)
        // Same squad: the chat the user is in stays.
        nav.selection = .team
        let other = b.appendingPathComponent("Whiteboards/y.board.json")
        WhiteboardMode.show(BoardRequest(file: other, project: b), nav: nav, chat: chatB)
        #expect(nav.selection == .team && nav.board?.file == other)
        #expect(WhiteboardMode.squad(of: file, in: [a, b]) == b)
    }

    /// The tool says "open" only for what the window really showed (Astra B35).
    @Test func theBoardToolReportsWhatTheWindowReallyShows() {
        let a = URL(fileURLWithPath: "/tmp/A", isDirectory: true), b = URL(fileURLWithPath: "/tmp/B", isDirectory: true)
        let file = b.appendingPathComponent("Whiteboards/x.board.json"), request = BoardRequest(file: file, project: b)
        func of(project: URL? = b, chat: URL? = b, shown: URL? = file, visible: Bool = true, active: Bool = true) -> BoardOutcome {
            BoardOutcome.of(request, project: project, chatSquad: chat, shown: shown, visible: visible, active: active)
        }
        #expect(of() == .shown)
        #expect(of(chat: URL(fileURLWithPath: "/tmp/B")) == .shown)   // the same folder, written without the slash
        #expect(of(active: false) == .background)
        #expect(of(visible: false) == .hidden)
        #expect(of(project: a) == .otherSquad)
        #expect(of(chat: a) == .notShown)                  // B's board beside A's chat does not count
        #expect(of(shown: nil) == .notShown)
        #expect(of(shown: b.appendingPathComponent("Whiteboards/old.board.json")) == .notShown)
        for outcome in [BoardOutcome.shown, .background, .hidden, .otherSquad, .notShown, .noWindow] {
            let answer = outcome.answer(file: file, project: b)
            let note = answer["note"] as? String ?? ""
            #expect(answer["file"] as? String == file.path && answer["project"] as? String == b.path)
            #expect(note.contains("\"B\"") && note.contains("Draw on it"))
            #expect((answer["opened"] as? Bool) == [.shown, .background].contains(outcome))
            // Only a board on screen is called open beside the chat.
            #expect(note.contains("is open beside the chat") == (outcome == .shown), "\(outcome)")
        }
        #expect(BoardOutcome.shown.answer(file: file, project: b)["status"] as? String == "open")
        #expect(BoardOutcome.hidden.answer(file: file, project: b)["status"] as? String == "not-visible")
        #expect(BoardOutcome.noWindow.answer(file: file, project: b)["status"] as? String == "not-shown")
    }

    @Test func theBoardToolWaitsForTheWindowsReport() async throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("board-wait-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: home) }
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        let settings = SettingsStore(file: home.appendingPathComponent("settings.json"), system: .en)
        let manager = SessionManager(agents: AgentStore(file: home.appendingPathComponent("agents.json")), settings: settings,
                                     routines: RoutineStore(file: home.appendingPathComponent("routines.json"), runFile: home.appendingPathComponent("runs.jsonl")),
                                     team: TeamLog(folder: home))
        let b = URL(fileURLWithPath: "/tmp/B", isDirectory: true)
        let request = BoardRequest(file: b.appendingPathComponent("Whiteboards/x.board.json"), project: b)
        // The window reports: that is the answer, a second report changes nothing.
        let reported = Task { @MainActor in await manager.showBoard(request, timeout: .seconds(30)) }
        while manager.requestedBoard == nil { await Task.yield() }
        #expect(manager.requestedBoard == request)
        manager.boardShown(request, .background)
        manager.boardShown(request, .shown)
        #expect(await reported.value == .background)
        // No window answers: not called open.
        let silent = BoardRequest(file: request.file, project: b)
        #expect(await manager.showBoard(silent, timeout: .milliseconds(50)) == .noWindow)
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
