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
