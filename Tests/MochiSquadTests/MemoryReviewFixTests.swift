import Foundation
import Testing
@testable import MochiSquad

/// The memory findings of the December review (C01, C02, C04, C11, C12, C13, C16, C17, C18, C21, C27): notes are never
/// written over, moved wrongly or re-serialised by accident, and the keeper checks new notes without holding the vault.
@MainActor @Suite struct MemoryReviewFixTests {
    private func folder(_ name: String = "memfix") throws -> URL {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("\(name)-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return root.resolvingSymlinksInPath()
    }

    private func write(_ text: String, _ url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try text.write(to: url, atomically: true, encoding: .utf8)
    }

    private func read(_ url: URL) throws -> String { try String(contentsOf: url, encoding: .utf8) }

    // MARK: C01 · a change saved elsewhere is never written over

    @Test func aSaveOnlyGoesThroughWhileTheFileIsAsLoaded() async throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let vault = Vault(root: root)
        let note = root.appendingPathComponent("Plan.md")
        try write("- loaded", note)
        try vault.save("- mine", to: "Plan.md", expecting: "- loaded")
        #expect(try read(note) == "- mine")
        // Obsidian (or an agent) saves meanwhile: the editor's next save must not replace it.
        try write("- theirs", note)
        #expect(throws: Vault.Failure.changed) { try vault.save("- mine, more", to: "Plan.md", expecting: "- mine") }
        #expect(try read(note) == "- theirs")
        // Both versions stay: the draft as a note of its own beside it.
        let copy = try vault.keepConflict("- mine, more", of: "Plan.md")
        #expect(copy.hasPrefix("Plan (") && copy.hasSuffix(").md") && !copy.contains("/"))
        #expect(try read(root.appendingPathComponent(copy)) == "- mine, more")
        #expect(try read(note) == "- theirs")
        // A second conflict in the same minute gets its own name.
        let second = try vault.keepConflict("- again", of: "Plan.md")
        #expect(second != copy)
        #expect(try read(root.appendingPathComponent(copy)) == "- mine, more")
    }

    @Test func aConflictCopyGoesToTheTopWhenTheFolderIsGone() throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let vault = Vault(root: root)
        let copy = try vault.keepConflict("- draft", of: "Gone/Plan.md")
        #expect(!copy.contains("/") && !FileManager.default.fileExists(atPath: root.appendingPathComponent("Gone").path))
        #expect(try read(root.appendingPathComponent(copy)) == "- draft")
    }

    // MARK: C02 · an unchanged note stays byte for byte

    private let rich = """
        ---
        # kept as written
        title: "Plan: Q1"
        tags:
          - shop
          - "launch"
        aliases: [Plan, 'Q1 plan']
        meta:
          owner: Mira
          nested:
            deep: true
        status:   active\u{20}\u{20}\u{20}
        ---
        # Body
        text
        """

    @Test func anUntouchedNoteComposesToExactlyItsText() {
        for text in [rich, "no block at all\n", "", "---\na: b\n---", "---\na: b\n---\n", "---\nnot closed\nbody", rich + "\n\n"] {
            let parts = VaultFile.split(text)
            #expect(parts.front + parts.body == text)
            let pairs = VaultFile.properties(of: text).pairs
            #expect(VaultFile.updating(front: parts.front, to: pairs) + parts.body == text)
            #expect(VaultFile.setting(properties: pairs, in: text) == text)
        }
    }

    @Test func editingOnePropertyKeepsEveryOtherLine() throws {
        var pairs = VaultFile.properties(of: rich).pairs
        let status = try #require(pairs.firstIndex { $0.key == "status" })
        pairs[status].value = "done"
        let written = VaultFile.setting(properties: pairs, in: rich)
        let expected = rich.replacingOccurrences(of: "status:   active   ", with: "status: done")
        #expect(written == expected)
        // The nested block and the lists are still there, as written.
        #expect(written.contains("meta:\n  owner: Mira\n  nested:\n    deep: true") && written.contains("tags:\n  - shop\n  - \"launch\""))
    }

    @Test func aListEditedStaysAListAndRemovedOrAddedOnesFitIn() throws {
        var pairs = VaultFile.properties(of: rich).pairs
        let tags = try #require(pairs.firstIndex { $0.key == "tags" })
        pairs[tags].value = "shop, launch, mugs"
        let aliases = try #require(pairs.firstIndex { $0.key == "aliases" })
        pairs[aliases].value = "Plan"
        pairs.removeAll { $0.key == "title" }
        pairs.append((key: "type", value: "plan"))
        let written = VaultFile.setting(properties: pairs, in: rich)
        #expect(written.contains("tags:\n  - shop\n  - launch\n  - mugs\naliases: [Plan]\nmeta:\n  owner: Mira"))
        #expect(!written.contains("title:") && written.contains("status:   active   \ntype: plan\n---\n# Body\ntext"))
        #expect(written.hasPrefix("---\n# kept as written\ntags:"))
        // Read back as the editor shows it.
        let back = VaultFile.properties(of: written).pairs
        #expect(back.first { $0.key == "tags" }?.value == "shop, launch, mugs" && back.first { $0.key == "type" }?.value == "plan")
    }

    @Test func propertiesAddedToANoteWithoutBlockAndAllRemoved() {
        #expect(VaultFile.setting(properties: [(key: "status", value: "new")], in: "# Body") == "---\nstatus: new\n---\n# Body")
        #expect(VaultFile.setting(properties: [], in: "---\nstatus: new\n---\n# Body") == "# Body")
        // A block with its own comment keeps it.
        #expect(VaultFile.setting(properties: [], in: "---\n# note\nstatus: new\n---\n# Body") == "---\n# note\n---\n# Body")
    }

    // MARK: C04 · a draft never brings back a moved or trashed note

    @Test func saveNeverCreatesAndCreateNeverReplaces() throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let vault = Vault(root: root)
        #expect(throws: Vault.Failure.notFound) { try vault.save("- draft", to: "Moved.md") }
        #expect(throws: Vault.Failure.notFound) { try vault.save("- draft", to: "Moved.md", expecting: "") }
        #expect(!FileManager.default.fileExists(atPath: root.appendingPathComponent("Moved.md").path))
        try vault.create("- one", at: "New.md")
        #expect(throws: Vault.Failure.exists) { try vault.create("- two", at: "New.md") }
        #expect(try read(root.appendingPathComponent("New.md")) == "- one")
    }

    @Test func treeActionsSaveTheOpenDraftFirst() async throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let vault = Vault(root: root)
        try write("- saved", root.appendingPathComponent("Plan.md"))
        try write("- other", root.appendingPathComponent("Other.md"))
        await vault.refresh()
        // The editor's draft is saved (to the note where it still is) before the note moves.
        var order = [String]()
        let id = UUID()
        vault.holdDraft(id) {
            order.append("flush")
            try? vault.save("- typed", to: "Plan.md", expecting: "- saved")
            return true
        }
        try vault.move("Plan.md", to: "Archive/Plan.md")
        #expect(order == ["flush"])
        #expect(try read(root.appendingPathComponent("Archive/Plan.md")) == "- typed")
        #expect(!FileManager.default.fileExists(atPath: root.appendingPathComponent("Plan.md").path))
        // The editor closing afterwards cannot put the note back at its old place.
        #expect(throws: Vault.Failure.notFound) { try vault.save("- typed", to: "Plan.md") }
        // A draft that cannot be saved stops the action: nothing moves, nothing goes to the Trash.
        vault.holdDraft(id) { false }
        #expect(throws: Vault.Failure.unsaved) { try vault.move("Other.md", to: "Archive/Other.md") }
        #expect(throws: Vault.Failure.unsaved) { try vault.trash("Other.md") }
        #expect(FileManager.default.fileExists(atPath: root.appendingPathComponent("Other.md").path))
        // Released by its editor, the hold is gone (a newer editor's hold is not released by an older one).
        vault.releaseDraft(UUID())
        #expect(throws: Vault.Failure.unsaved) { try vault.move("Other.md", to: "Archive/Other.md") }
        vault.releaseDraft(id)
        try vault.move("Other.md", to: "Archive/Other.md")
    }

    // MARK: C11, C12, C13, C17 · the keeper

    @Test func notesFromBeforeAreOnlyNotedNewOnesAreChecked() async throws {
        let root = try folder(), history = try folder("history")
        defer { try? FileManager.default.removeItem(at: root); try? FileManager.default.removeItem(at: history) }
        let old = root.appendingPathComponent("Old.md")
        try write("- password: from-before", old)
        let keeper = MemoryKeeper(history: history)
        keeper.use(root)
        await keeper.look()   // the first look: what is there is only noted
        #expect(try read(old) == "- password: from-before" && keeper.removed.isEmpty)
        // An agent writes a new note with a secret after the start: it is checked as a whole.
        let new = root.appendingPathComponent("Squads/New.md")
        try write("- Uses Shopify\n- api_key: sk-abcdefghijklmnopqrstu", new)
        await keeper.look()
        #expect(try read(new) == "- Uses Shopify\n- api_key: " + MemoryKeeper.redaction)
        #expect(keeper.removed.first?.note == "New" && keeper.removed.first?.new == true)
        #expect(keeper.versions(of: new).isEmpty)   // nothing came before it
        // The old note is still left alone; a later line in it is checked as before.
        #expect(try read(old) == "- password: from-before")
    }

    @Test func aNewRunOnlyNotesWhatChangedWhileTheAppWasClosed() async throws {
        let root = try folder(), history = try folder("history")
        defer { try? FileManager.default.removeItem(at: root); try? FileManager.default.removeItem(at: history) }
        let note = root.appendingPathComponent("Plan.md")
        try write("- first", note)
        let first = MemoryKeeper(history: history)
        first.use(root)
        await first.look()
        try await Task.sleep(for: .milliseconds(20))
        try write("- first\n- token: written-while-closed", note)
        let second = MemoryKeeper(history: history)
        second.use(root)
        await second.look()
        #expect(try read(note) == "- first\n- token: written-while-closed")
        // From then on, changes are compared with what this run saw.
        try write("- first\n- token: written-while-closed\n- password: hunter2", note)
        await second.look()
        #expect(try read(note) == "- first\n- token: written-while-closed\n- password: " + MemoryKeeper.redaction)
    }

    @Test func theKeeperNeverReplacesANewerChange() throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let note = root.appendingPathComponent("Plan.md")
        try write("- password: hunter2", note)
        let read = try Data(contentsOf: note)
        // An agent writes on between the keeper's read and its write.
        try write("- password: hunter2\n- Ships on Mondays", note)
        #expect(MemoryKeeper.replace(note, ifStill: read, with: "- " + MemoryKeeper.redaction) == .changed)
        #expect(try self.read(note) == "- password: hunter2\n- Ships on Mondays")
        #expect(MemoryKeeper.replace(note, ifStill: try Data(contentsOf: note), with: "checked") == .done)
        #expect(try self.read(note) == "checked")
    }

    @Test func aRestoreStopsWhenTheCurrentVersionCannotBeKept() async throws {
        let root = try folder(), history = try folder("history")
        defer {
            try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: history.path)
            try? FileManager.default.removeItem(at: root); try? FileManager.default.removeItem(at: history)
        }
        let note = root.appendingPathComponent("Plan.md")
        try write("- first", note)
        let keeper = MemoryKeeper(history: history)
        keeper.use(root)
        await keeper.look()
        try await Task.sleep(for: .milliseconds(20))
        try write("- second", note)
        await keeper.look()
        let version = try #require(keeper.versions(of: note).first)
        // The versions folder can no longer be written: the restore must not go ahead.
        let place = version.url.deletingLastPathComponent()
        try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: place.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: place.path) }
        await #expect(throws: MemoryKeeper.Failure.self) { try await keeper.restore(version, to: note) }
        #expect(try read(note) == "- second")
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: place.path)
        try await keeper.restore(version, to: note)
        #expect(try read(note) == "- first" && keeper.versions(of: note).count == 2)
    }

    @Test func aNoteRenamedOutsideKeepsItsHistoryAndIsNotNew() async throws {
        let root = try folder(), history = try folder("history")
        defer { try? FileManager.default.removeItem(at: root); try? FileManager.default.removeItem(at: history) }
        let note = root.appendingPathComponent("Plan.md")
        try write("- first\n- password: from-before", note)
        let keeper = MemoryKeeper(history: history)
        keeper.use(root)
        await keeper.look()
        try await Task.sleep(for: .milliseconds(20))
        try write("- first\n- password: from-before\n- second", note)
        await keeper.look()
        #expect(keeper.versions(of: note).count == 1)
        // Obsidian renames it: the same file under a new name.
        let renamed = root.appendingPathComponent("Folder/Plan Q1.md")
        try FileManager.default.createDirectory(at: renamed.deletingLastPathComponent(), withIntermediateDirectories: true)
        try FileManager.default.moveItem(at: note, to: renamed)
        await keeper.look()
        #expect(try read(renamed) == "- first\n- password: from-before\n- second")
        #expect(keeper.versions(of: renamed).count == 1 && keeper.versions(of: note).isEmpty)
    }

    @Test func aQuietLookIsCheapAndHoldsNoTexts() async throws {
        let root = try folder(), history = try folder("history")
        defer { try? FileManager.default.removeItem(at: root); try? FileManager.default.removeItem(at: history) }
        let body = String(repeating: "- a line of memory that is long enough to count\n", count: 40)
        for index in 0..<1500 { try write(body + "\(index)", root.appendingPathComponent("F\(index % 30)/N\(index).md")) }
        let keeper = MemoryKeeper(history: history)
        keeper.use(root)
        let clock = ContinuousClock(), first = clock.now
        await keeper.look()
        let reading = clock.now - first
        // The texts lie on disk beside the versions, not in memory.
        let seen = MemoryKeeper.place(of: "F0/N0.md", root: root, history: history).appendingPathComponent("seen.txt")
        #expect(try read(seen) == body + "0")
        // Looks without changes only compare dates and sizes: far cheaper than the first look, which read every note.
        // (Measured against it rather than a fixed time, so a busy machine running other tests does not decide.)
        // The quickest of five quiet looks counts: a busy moment of the machine slows one look, not all of them.
        var each = Duration.seconds(3600)
        for _ in 0..<5 {
            let start = clock.now
            await keeper.look()
            each = min(each, clock.now - start)
        }
        #expect(each < reading / 2, "a quiet look took \(each), the first \(reading)")
    }

    // MARK: C16 · links keep the note they meant

    @Test func renamingKeepsLinksToAnotherNoteOfTheSameName() async throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let vault = Vault(root: root)
        try write("notes of the shop", root.appendingPathComponent("Shop/Notes.md"))
        try write("notes of the blog", root.appendingPathComponent("Blog/Notes.md"))
        try write("See [[Notes]] and [[Notes#Plans|plans]]", root.appendingPathComponent("Shop/Shop.md"))
        try write("See [[Notes]]", root.appendingPathComponent("Blog/Today.md"))
        try vault.move("Shop/Notes.md", to: "Shop/Ideas.md")
        #expect(try vault.text(of: "Shop/Shop.md") == "See [[Ideas]] and [[Ideas#Plans|plans]]")
        #expect(try vault.text(of: "Blog/Today.md") == "See [[Notes]]")
    }

    @Test func movingFollowsPathLinksAndKeepsLinksMeaningTheSame() async throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let vault = Vault(root: root)
        try write("ads", root.appendingPathComponent("Shop/Jobs/Ads.md"))
        try write("blog ads", root.appendingPathComponent("Blog/Ads.md"))
        try write("`🙂 [[Shop/Jobs/Ads]]` [[Shop/Jobs/Ads]], [[Shop/Jobs/Ads.md|file]], [[Ads]], [[Blog/Ads]]", root.appendingPathComponent("Shop/Shop.md"))
        try write("[[Ads]]", root.appendingPathComponent("Blog/Blog.md"))
        try vault.move("Shop/Jobs/Ads.md", to: "Archive/Ads.md")
        // Path links get the new path; a bare name that would now find the blog's note names the moved one by path;
        // code stays as written (an emoji in it does not shift what follows); links to the blog's note are untouched.
        #expect(try vault.text(of: "Shop/Shop.md") == "`🙂 [[Shop/Jobs/Ads]]` [[Archive/Ads]], [[Archive/Ads.md|file]], [[Archive/Ads]], [[Blog/Ads]]")
        #expect(try vault.text(of: "Blog/Blog.md") == "[[Ads]]")
        // A folder moved with its notes: links into it follow too ([[Ads]] from the top meant the blog's, the shorter path).
        try write("[[Archive/Ads]] [[Ads|x]]", root.appendingPathComponent("Index.md"))
        try vault.move("Archive", to: "Old/Archive")
        #expect(try vault.text(of: "Index.md") == "[[Old/Archive/Ads]] [[Ads|x]]")
    }

    @Test func onlyLinksToTheMovedNoteAreRewritten() throws {
        let before = VaultResolver(paths: ["A.md", "B.md"]), after = VaultResolver(paths: ["A.md", "C.md"])
        #expect(Vault.relinked("[[B]] [[A]]", from: "A.md", now: "A.md", before: before, after: after, moved: ["B.md": "C.md"]) == "[[C]] [[A]]")
    }

    // MARK: C18 · the search gives way to a newer one

    @Test func aCancelledSearchStopsEarly() async throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let note = root.appendingPathComponent("Budget.md")
        try write("budget", note)
        let task = Task.detached { () -> Int in
            withUnsafeCurrentTask { $0?.cancel() }
            return Vault.search("budget", in: ["Budget.md": note]).count
        }
        #expect(await task.value == 0)
        #expect(Vault.search("budget", in: ["Budget.md": note]).count == 1)
    }

    // MARK: C21 · the history follows its note

    @Test func movingANoteInTheAppMovesItsVersions() async throws {
        let root = try folder(), history = try folder("history")
        defer { try? FileManager.default.removeItem(at: root); try? FileManager.default.removeItem(at: history) }
        let keeper = MemoryKeeper(history: history)
        let vault = Vault(root: root, keeper: keeper)
        let note = root.appendingPathComponent("Shop/Plan.md")
        try write("- first", note)
        keeper.use(root)
        await keeper.look()
        try await Task.sleep(for: .milliseconds(20))
        try write("- first\n- second", note)
        await keeper.look()
        #expect(keeper.versions(of: note).count == 1)
        try vault.move("Shop", to: "Squads/Shop")
        await keeper.settle()
        let moved = root.appendingPathComponent("Squads/Shop/Plan.md")
        #expect(keeper.versions(of: moved).count == 1 && keeper.versions(of: note).isEmpty)
        try vault.move("Squads/Shop/Plan.md", to: "Squads/Shop/Plan Q1.md")
        await keeper.settle()
        let renamed = root.appendingPathComponent("Squads/Shop/Plan Q1.md")
        #expect(keeper.versions(of: renamed).count == 1 && keeper.versions(of: moved).isEmpty)
        // Not taken for a new note afterwards.
        await keeper.look()
        #expect(keeper.removed.isEmpty)
        #expect(try read(renamed) == "- first\n- second")
    }

    // MARK: C27 · the page's watch ends with the page

    @Test func theWatchEndsWithItsTask() async throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let vault = Vault(root: root)
        await vault.refresh()
        let watch = Task { await vault.keepFresh() }
        watch.cancel()
        // It ends (rather than looping on), and nothing scans the vault afterwards.
        await watch.value
        try write("new", root.appendingPathComponent("Later.md"))
        try await Task.sleep(for: .milliseconds(2300))
        #expect(vault.scan.notes.isEmpty)
    }
}
