import Foundation
import Testing
@testable import MochiSquad

/// The whiteboard's editing basics: moving several cards, copies that stand beside their originals, sizes, and taking
/// steps back and forth, also through the window's own Undo menu.
@MainActor @Suite struct BoardEditingTests {
    private func board(_ nodes: [BoardDoc.Node], edges: [BoardDoc.Edge] = []) throws -> (BoardModel, URL) {
        let squad = FileManager.default.temporaryDirectory.appendingPathComponent("board-edit-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: squad.appendingPathComponent("Whiteboards"), withIntermediateDirectories: true)
        let root = squad.resolvingSymlinksInPath()
        let file = root.appendingPathComponent("Whiteboards/edit.board.json")
        try JSONEncoder().encode(BoardDoc(title: "Edit", layout: "free", nodes: nodes, edges: edges)).write(to: file)
        return (BoardModel(file: file), root)
    }

    private func node(_ model: BoardModel, _ id: String) -> BoardDoc.Node? { model.doc.nodes.first { $0.id == id } }

    @Test func severalCardsMoveAsOneAndComeBack() async throws {
        let (model, root) = try board([.init(id: "a", text: "A", x: 0, y: 0), .init(id: "b", text: "B", x: 300, y: 0), .init(id: "c", text: "C", x: 600, y: 0)])
        defer { try? FileManager.default.removeItem(at: root) }
        model.move(["a", "b"], by: CGSize(width: 40, height: 100))
        await model.settle()
        #expect(node(model, "a")?.x == 40 && node(model, "a")?.y == 100)
        #expect(node(model, "b")?.x == 340 && node(model, "b")?.y == 100)
        #expect(node(model, "c")?.x == 600 && node(model, "c")?.y == 0)
        model.undo()
        await model.settle()
        #expect(node(model, "a")?.x == 0 && node(model, "b")?.x == 300)
        model.redo()
        await model.settle()
        #expect(node(model, "a")?.x == 40 && node(model, "b")?.y == 100)
        // Nothing to take back twice; a new step clears what could be brought again.
        model.undo(); model.undo(); model.undo()
        await model.settle()
        #expect(node(model, "a")?.x == 0 && model.undoable.isEmpty)
        model.move("c", to: CGPoint(x: 10, y: 10))
        #expect(model.redoable.isEmpty)
    }

    @Test func aCopyStandsBesideItsOriginalWithItsConnections() async throws {
        let (model, root) = try board([.init(id: "a", text: "A", x: 0, y: 0), .init(id: "b", text: "B", x: 0, y: 200), .init(id: "c", text: "C", x: 0, y: 400)],
                                      edges: [.init(from: "a", to: "b"), .init(from: "b", to: "c")])
        defer { try? FileManager.default.removeItem(at: root) }
        let width = try #require(model.plan.frames["a"]).width
        let copies = model.duplicate(["a", "b"])
        await model.settle()
        #expect(copies.count == 2 && copies.isDisjoint(with: ["a", "b", "c"]))
        #expect(Set(model.doc.nodes.map(\.id)).count == model.doc.nodes.count)
        for id in copies {
            let copy = try #require(node(model, id))
            // Beside the originals, a small gap apart: neither hides the other.
            #expect(copy.x == Double(width + 24) && (copy.y == 0 || copy.y == 200))
        }
        // The line between the two copied cards is copied too; the one to the card left behind is not.
        let copiedEdges = (model.doc.edges ?? []).filter { copies.contains($0.from) || copies.contains($0.to) }
        #expect(copiedEdges.count == 1 && copies.contains(copiedEdges[0].from) && copies.contains(copiedEdges[0].to))
        // Pasting keeps the small diagonal offset.
        let pasted = model.duplicate(["c"], offset: 40)
        await model.settle()
        #expect(pasted.count == 1 && node(model, pasted.first!)?.x == 40 && node(model, pasted.first!)?.y == 440)
    }

    @Test func aCardKeepsTheSizeItWasGivenAndCanLetItGo() async throws {
        let (model, root) = try board([.init(id: "a", text: "A", x: 0, y: 0), .init(id: "r", text: "R", shape: "circle", x: 400, y: 0)])
        defer { try? FileManager.default.removeItem(at: root) }
        let natural = try #require(model.plan.frames["a"]).size
        model.resize("a", to: CGSize(width: 320, height: 150))
        await model.settle()
        #expect(node(model, "a")?.w == 320 && node(model, "a")?.h == 150)
        #expect(model.plan.frames["a"]?.size == CGSize(width: 320, height: 150))
        // A circle stays round, whatever is asked.
        model.resize("r", to: CGSize(width: 300, height: 120))
        await model.settle()
        let round = try #require(model.plan.frames["r"])
        #expect(round.width == round.height)
        // Sizes out of reason are kept within bounds by the file's own cleaning.
        model.resize("a", to: CGSize(width: 5, height: 9_000))
        await model.settle()
        #expect((node(model, "a")?.w ?? 0) >= 60 && (node(model, "a")?.h ?? .infinity) <= 1200)
        model.naturalSize("a")
        await model.settle()
        #expect(node(model, "a")?.w == nil && model.plan.frames["a"]?.size == natural)
    }

    @Test func theWindowsUndoMenuTakesBackABoardStep() async throws {
        let (model, root) = try board([.init(id: "a", text: "A", x: 0, y: 0)])
        defer { try? FileManager.default.removeItem(at: root) }
        let manager = UndoManager()
        manager.groupsByEvent = false
        model.undoManager = manager
        manager.beginUndoGrouping()
        model.change { $0.nodes[0].text = "Changed" }
        manager.endUndoGrouping()
        await model.settle()
        #expect(manager.canUndo && manager.undoActionName == t("Whiteboard change", "Whiteboard-Änderung"))
        manager.undo()
        await model.settle()
        #expect(node(model, "a")?.text == "A" && manager.canRedo)
        manager.redo()
        await model.settle()
        #expect(node(model, "a")?.text == "Changed" && manager.canUndo)
    }
}
