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

    // MARK: Undo takes back only the user's own step (C03)

    /// The agent writes the file (as it would, between two of the user's steps), and the board reads it.
    private func agent(_ model: BoardModel, _ edit: (inout BoardDoc) -> Void) async throws {
        await model.settle()
        var disk = try #require(BoardDoc.read(model.file))
        edit(&disk)
        try JSONEncoder().encode(disk).write(to: model.file)
        model.poll()
    }

    private func disk(_ model: BoardModel) -> BoardDoc? { BoardDoc.read(model.file) }

    @Test func undoAfterTheAgentAddedACardKeepsThatCard() async throws {
        let (model, root) = try board([.init(id: "a", text: "A", x: 0, y: 0)])
        defer { try? FileManager.default.removeItem(at: root) }
        model.move("a", to: CGPoint(x: 200, y: 100))
        try await agent(model) { $0.nodes.append(.init(id: "b", text: "Added by the agent", x: 600, y: 0)) }
        #expect(node(model, "b") != nil)
        model.undo()
        await model.settle()
        #expect(node(model, "a")?.x == 0 && node(model, "a")?.y == 0)
        #expect(node(model, "b")?.text == "Added by the agent")
        let file = try #require(disk(model))
        #expect(file.nodes.map(\.id) == ["a", "b"] && file.nodes[0].x == 0)
    }

    @Test func undoOfAMoveKeepsTheAgentsEditOfAnotherCard() async throws {
        let (model, root) = try board([.init(id: "a", text: "A", x: 0, y: 0), .init(id: "c", text: "C", x: 400, y: 0)])
        defer { try? FileManager.default.removeItem(at: root) }
        model.move("a", to: CGPoint(x: 50, y: 50))
        try await agent(model) { doc in doc.nodes[1].text = "C, written again by the agent"; doc.nodes[1].x = 420 }
        #expect(node(model, "c")?.x == 420)
        model.undo()
        await model.settle()
        #expect(node(model, "a")?.x == 0)
        #expect(node(model, "c")?.text == "C, written again by the agent" && node(model, "c")?.x == 420)
        #expect(disk(model)?.nodes.first { $0.id == "c" }?.x == 420)
    }

    @Test func undoOfADeleteBringsTheCardAndItsLinksBackBesideTheAgentsWork() async throws {
        let (model, root) = try board([.init(id: "a", text: "A", x: 0, y: 0), .init(id: "b", text: "B", x: 300, y: 0), .init(id: "c", text: "C", x: 600, y: 0)],
                                      edges: [.init(from: "a", to: "b"), .init(from: "b", to: "c")])
        defer { try? FileManager.default.removeItem(at: root) }
        model.change { doc in doc.nodes.removeAll { $0.id == "b" } }
        await model.settle()
        #expect(node(model, "b") == nil && (model.doc.edges ?? []).isEmpty)
        try await agent(model) { doc in
            doc.nodes.append(.init(id: "d", text: "D", x: 900, y: 0))
            doc.edges = [.init(from: "c", to: "d")]
        }
        model.undo()
        await model.settle()
        // Back in its old place, with both its links; the agent's card and link stay.
        #expect(model.doc.nodes.map(\.id) == ["a", "b", "c", "d"], "\(model.doc.nodes.map(\.id)) disk \(disk(model)?.nodes.map(\.id) ?? [])")
        #expect(Set((model.doc.edges ?? []).map(\.id)) == ["a→b", "b→c", "c→d"])
        #expect(Set((disk(model)?.edges ?? []).map(\.id)) == ["a→b", "b→c", "c→d"])
    }

    @Test func redoAfterAnAgentChangeKeepsTheAgentsChange() async throws {
        let (model, root) = try board([.init(id: "a", text: "A", x: 0, y: 0), .init(id: "c", text: "C", x: 400, y: 0)])
        defer { try? FileManager.default.removeItem(at: root) }
        model.change { $0.nodes[0].text = "A, renamed" }
        model.undo()
        await model.settle()
        #expect(node(model, "a")?.text == "A")
        try await agent(model) { doc in
            doc.nodes[1].text = "C by the agent"
            doc.nodes.append(.init(id: "e", text: "E", x: 0, y: 300))
        }
        model.redo()
        await model.settle()
        #expect(node(model, "a")?.text == "A, renamed")
        #expect(node(model, "c")?.text == "C by the agent" && node(model, "e") != nil)
        #expect(disk(model)?.nodes.count == 3)
    }

    @Test func undoOfASeveralCardMoveLeavesTheAgentsCardsAlone() async throws {
        let (model, root) = try board([.init(id: "a", text: "A", x: 0, y: 0), .init(id: "b", text: "B", x: 300, y: 0), .init(id: "c", text: "C", x: 600, y: 0)])
        defer { try? FileManager.default.removeItem(at: root) }
        model.move(["a", "b"], by: CGSize(width: 40, height: 100))
        // The agent adds a card and moves one the user did not touch; it also moves "b" a little further.
        try await agent(model) { doc in
            doc.nodes.append(.init(id: "n", text: "New", x: 0, y: 500))
            doc.nodes[2].y = 77
            doc.nodes[1].text = "B, renamed by the agent"
        }
        model.undo()
        await model.settle()
        #expect(node(model, "a")?.x == 0 && node(model, "a")?.y == 0)
        // Field by field: the user's move of "b" is taken back, the agent's new text stays.
        #expect(node(model, "b")?.x == 300 && node(model, "b")?.y == 0 && node(model, "b")?.text == "B, renamed by the agent")
        #expect(node(model, "c")?.y == 77 && node(model, "n") != nil)
    }

    @Test func undoOfADuplicateRemovesOnlyTheCopies() async throws {
        let (model, root) = try board([.init(id: "a", text: "A", x: 0, y: 0), .init(id: "b", text: "B", x: 0, y: 200)],
                                      edges: [.init(from: "a", to: "b")])
        defer { try? FileManager.default.removeItem(at: root) }
        let copies = model.duplicate(["a", "b"])
        #expect(copies.count == 2)
        try await agent(model) { $0.nodes.append(.init(id: "z", text: "Z", x: 900, y: 900)) }
        model.undo()
        await model.settle()
        #expect(Set(model.doc.nodes.map(\.id)) == ["a", "b", "z"])
        #expect((model.doc.edges ?? []).map(\.id) == ["a→b"])
        #expect(Set(disk(model)?.nodes.map(\.id) ?? []) == ["a", "b", "z"])
        // Brought again: the same copies, beside the agent's card.
        model.redo()
        await model.settle()
        #expect(Set(model.doc.nodes.map(\.id)) == Set(["a", "b", "z"]).union(copies))
    }

    @Test func undoOfAnAddKeepsACardTheAgentChangedSince() async throws {
        let (model, root) = try board([.init(id: "a", text: "A", x: 0, y: 0)])
        defer { try? FileManager.default.removeItem(at: root) }
        model.change { $0.nodes.append(.init(id: "s", text: "Sticky", x: 300, y: 0)) }
        try await agent(model) { doc in doc.nodes[1].text = "Sticky, answered by the agent" }
        model.undo()
        await model.settle()
        #expect(node(model, "s")?.text == "Sticky, answered by the agent")
    }

    @Test func theUndoListKeepsAHundredSteps() async throws {
        let (model, root) = try board([.init(id: "a", text: "A", x: 0, y: 0)])
        defer { try? FileManager.default.removeItem(at: root) }
        for i in 1...105 { model.move("a", to: CGPoint(x: Double(i), y: 0)) }
        await model.settle()
        #expect(model.undoable.count == 100)
        for _ in 0..<100 { model.undo() }
        await model.settle()
        #expect(node(model, "a")?.x == 5 && model.undoable.isEmpty)
    }
}
