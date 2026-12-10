import Foundation
import Testing
@testable import MochiSquad

/// Launch audit of 10 Dec 2026, Mochi Memory: the secret filter takes out only secrets, and only the secret part of a
/// line (33, 35); moving the memory takes every note and folder along (34); a name can change only in its capitals (40).
@MainActor @Suite struct MemorySecretFilterTests {
    private func folder(_ name: String = "memlaunch") throws -> URL {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("\(name)-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return root.resolvingSymlinksInPath()
    }

    private func write(_ text: String, _ url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try text.write(to: url, atomically: true, encoding: .utf8)
    }

    private func read(_ url: URL) throws -> String { try String(contentsOf: url, encoding: .utf8) }

    /// The lines scripts/memory.py is tested with as well (Tests/python/test_memory_secrets.py).
    private struct Fixture: Decodable {
        let plain: [String]
        let secret: [[Line]]
        enum Line: Decodable {
            case text(String), parts([String])
            init(from decoder: Decoder) throws {
                let container = try decoder.singleValueContainer()
                if let text = try? container.decode(String.self) { self = .text(text) } else { self = .parts(try container.decode([String].self)) }
            }
        }
    }

    private func fixture() throws -> Fixture {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("python/fixtures/secret_lines.json")
        return try JSONDecoder().decode(Fixture.self, from: Data(contentsOf: url))
    }

    // MARK: 33 · paths and web addresses are no secrets

    @Test func pathsAddressesAndPlainSentencesAreNoSecrets() throws {
        for line in try fixture().plain {
            #expect(SecretFilter.ranges(in: line).isEmpty, "\(line)")
            #expect(!MemoryStore.looksSecret(line), "\(line)")
        }
    }

    // MARK: 35 · the usual ways of writing a password down are caught, only the secret part

    @Test func onlyTheSecretPartOfALineIsFound() throws {
        for pair in try fixture().secret {
            guard case .text(let line) = pair[0], case .parts(let parts) = pair[1] else { Issue.record("bad fixture"); continue }
            #expect(MemoryStore.looksSecret(line), "\(line)")
            #expect(SecretFilter.ranges(in: line).map { String(line[$0]) } == parts, "\(line)")
        }
    }

    @Test func randomRunsAndWordRuns() {
        #expect(SecretFilter.looksRandom("wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY"))
        #expect(SecretFilter.looksRandom("9f86d081884c7d659a2feaa0c55ad015a3bf4f1b"))
        #expect(!SecretFilter.looksRandom("Documents/Bewerbungen/2026/Anschreiben_Firma_Musterfirma"))
        #expect(!SecretFilter.looksRandom("Liste_der_Bundesautobahnen_in_Deutschland"))
        #expect(!SecretFilter.looksRandom("abcdefghijklmnopqrstuvwxyzabcdefghijklmn"))
    }

    @Test func theRestOfTheLineStaysAndTheMarkerIsNotCaughtAgain() {
        let line = "- Passwort für Netflix: hunter22 · Mira · 2026-12-10 %%mochi:1 user%%"
        let checked = MemoryKeeper.withoutSecrets(line, before: "")
        #expect(checked == "- Passwort für Netflix: " + MemoryKeeper.redaction + " · Mira · 2026-12-10 %%mochi:1 user%%")
        #expect(MemoryKeeper.withoutSecrets(checked, before: "") == checked)
        #expect(MemoryStore.parse(line: checked, index: 0)?.source?.user == true)
        let path = "- Created /Users/anna/Documents/Bewerbungen/2026/Anschreiben_Firma_Musterfirma.pdf"
        let link = "- https://www.zeit.de/politik/deutschland/2026-11/bundestag-haushalt-einigung-koalition"
        #expect(MemoryKeeper.withoutSecrets(path + "\n" + link, before: "") == path + "\n" + link)
        let both = "Key ghp_A1b2C3d4E5f6G7h8I9j0K1l2M3n4O5p6Q7r8 for /Users/anna/Projekte/Musterfirma/Website_Relaunch_2026"
        #expect(MemoryKeeper.withoutSecrets(both, before: "") == "Key " + MemoryKeeper.redaction + " for /Users/anna/Projekte/Musterfirma/Website_Relaunch_2026")
    }

    @Test func factsWithPathsOrLinksAreRememberedPasswordsAreNot() throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = MemoryStore(folder: root)
        try store.remember("CV lies in /Users/anna/Documents/Bewerbungen/2026/Lebenslauf_Anna_Musterfrau_final.pdf", project: nil,
                           author: "Mira", source: MemorySource(user: true))
        try store.remember("Job ad: https://www.stepstone.de/stellenangebote--Senior-Projektmanager-m-w-d-Berlin-Musterfirma-GmbH--12345678.html",
                           project: nil, author: "Mira", source: MemorySource(user: true))
        #expect(store.entries(for: nil).count == 2)
        #expect(throws: MemoryStore.Failure.self) {
            try store.remember("Passwort für Netflix: hunter22", project: nil, author: "Mira", source: MemorySource(user: true))
        }
    }

    @Test func theKeeperLeavesPathsInANewDailyNoteAndHidesOnlyThePassword() async throws {
        let root = try folder(), history = try folder("history")
        defer { try? FileManager.default.removeItem(at: root); try? FileManager.default.removeItem(at: history) }
        let keeper = MemoryKeeper(history: history)
        keeper.use(root)
        await keeper.look()
        let daily = root.appendingPathComponent("01 Tagesnotizen/2026-12/2026-12-10.md")
        let text = "# 10. Dezember\n- Created /Users/anna/Documents/Bewerbungen/2026/Anschreiben_Firma_Musterfirma.pdf\n"
            + "- https://de.wikipedia.org/wiki/Liste_der_Bundesautobahnen_in_Deutschland\n- Passwort für Netflix: hunter22 (for the TV)"
        try write(text, daily)
        await keeper.look()
        #expect(try read(daily) == text.replacingOccurrences(of: "hunter22", with: MemoryKeeper.redaction))
        #expect(keeper.removed.first?.note == "2026-12-10" && keeper.removed.first?.new == true)
        // A note with paths and links only is left exactly as it is, and nothing is reported.
        let other = root.appendingPathComponent("00 Eingang/Links.md")
        let links = "- https://www.zeit.de/politik/deutschland/2026-11/bundestag-haushalt-einigung-koalition\n- ~/Desktop/Projekte/Mochi/Unterlagen/Praesentation_Kunde_Final_2026_12_10.key"
        try write(links, other)
        let before = keeper.removed.count
        await keeper.look()
        #expect(try read(other) == links && keeper.removed.count == before)
    }

    // MARK: 34 · the whole memory moves, in its folders, nothing written over

    @Test func everyNoteAndFolderMovesAndNothingIsWrittenOver() async throws {
        let home = try folder(), history = try folder("history"), fm = FileManager.default
        defer { try? fm.removeItem(at: home); try? fm.removeItem(at: history) }
        let old = home.appendingPathComponent("Mochi Memory", isDirectory: true), new = home.appendingPathComponent("Vault/Mochi Memory", isDirectory: true)
        let store = MemoryStore(folder: old)
        store.arrange(projects: [URL(fileURLWithPath: "/tmp/Shop")])
        try store.remember("Likes tea", project: nil, author: "Mira", source: MemorySource(user: true))
        try store.remember("Ships on Mondays", project: "/tmp/Shop", author: "Mira", source: MemorySource(user: true))
        let files = ["01 Tagesnotizen/2026-12/2026-12-01.md": "---\ntype: daily\n---\n# 1. Dezember\n- Index\n",
                     "00 Eingang/Idee.md": "- an idea from the inbox\n",
                     "03 Abläufe/Rechnung schreiben.md": "1. Open the template\n",
                     "09 Archiv/Alt.md": "---\nmochi: project\nproject: /tmp/Old\n---\n- archived\n",
                     "Eigene Notizen/Rezepte/Kuchen.md": "# Kuchen\n",
                     "Anhaenge/bild.png": "\u{89}PNG not really"]
        for (path, text) in files { try write(text, old.appendingPathComponent(path)) }
        try fm.createDirectory(at: old.appendingPathComponent("Leer/Auch leer"), withIntermediateDirectories: true)
        let source = home.appendingPathComponent("guide.txt")
        try "Tone: calm".write(to: source, atomically: true, encoding: .utf8)
        try MemoryDocuments.add(source, memory: old, project: nil)
        // A link is never followed: it stays and is reported.
        try fm.createSymbolicLink(at: old.appendingPathComponent("Verknüpfung.md"), withDestinationURL: source)
        // In the new folder, a note of the same name and a file where a folder should go are already there.
        try write("- the vault's own idea\n", new.appendingPathComponent("00 Eingang/Idee.md"))
        try write("not a folder", new.appendingPathComponent("Anhaenge"))
        // An earlier version of the daily note.
        let keeper = MemoryKeeper(history: history)
        keeper.use(old)
        try MemoryKeeper.keepVersion("- earlier", in: MemoryKeeper.place(of: "01 Tagesnotizen/2026-12/2026-12-01.md", root: old.resolvingSymlinksInPath(),
                                                                         history: history), always: true)

        let result = store.move(to: new, keeper: keeper)
        #expect(result.switched)
        #expect(result.stayed == ["Verknüpfung.md"])
        #expect(result.renamed == ["00 Eingang/Idee (Mochi).md", "Anhaenge (Mochi)"])
        // Everything is in the new folder, in its folders; nothing there was written over.
        for (path, text) in files where !path.hasPrefix("00 Eingang") && !path.hasPrefix("Anhaenge") {
            #expect(try read(new.appendingPathComponent(path)) == text, "\(path)")
        }
        #expect(try read(new.appendingPathComponent("00 Eingang/Idee.md")) == "- the vault's own idea\n")
        #expect(try read(new.appendingPathComponent("00 Eingang/Idee (Mochi).md")) == "- an idea from the inbox\n")
        #expect(try read(new.appendingPathComponent("Anhaenge")) == "not a folder")
        #expect(try read(new.appendingPathComponent("Anhaenge (Mochi)/bild.png")) == "\u{89}PNG not really")
        #expect(fm.fileExists(atPath: new.appendingPathComponent("Leer/Auch leer").path))
        #expect(fm.fileExists(atPath: new.appendingPathComponent("02 Squads/Shop/Shop.md").path))
        #expect(store.folder == new && store.entries(for: nil).map(\.text) == ["Likes tea"])
        #expect(store.entries(for: "/tmp/Shop").map(\.text) == ["Ships on Mondays"])
        #expect(MemoryDocuments.list(memory: new, project: nil).count == 1)
        // The old folder keeps only what stayed.
        #expect(try fm.contentsOfDirectory(atPath: old.path).filter { !$0.hasPrefix(".") } == ["Verknüpfung.md"])
        // The daily note keeps its earlier version.
        await keeper.settle()
        keeper.use(new)
        #expect(keeper.versions(of: new.appendingPathComponent("01 Tagesnotizen/2026-12/2026-12-01.md")).count == 1)
        // The page says what was renamed and what stayed, and where.
        let notice = try #require(MemoryView.moveNotice(result, old: old))
        #expect(notice.contains("Idee (Mochi).md") && notice.contains("Verknüpfung.md") && notice.contains(old.lastPathComponent))
        #expect(MemoryView.moveNotice(.init(switched: true, stayed: []), old: old) == nil)
    }

    @Test func aFolderAroundTheNewOneStaysWhereItIs() throws {
        let home = try folder(), fm = FileManager.default
        defer { try? fm.removeItem(at: home) }
        // The memory was a parent folder of a vault; connecting the vault must not pull the vault into itself.
        let old = home.appendingPathComponent("Documents", isDirectory: true)
        let new = old.appendingPathComponent("Notes/Mochi Memory", isDirectory: true)
        let store = MemoryStore(folder: old)
        try store.remember("Likes tea", project: nil, author: "Mira", source: MemorySource(user: true))
        try write("# Vault note\n", old.appendingPathComponent("Notes/Projekt.md"))
        try write("- mine\n", old.appendingPathComponent("Eigene/Notiz.md"))
        let result = store.move(to: new)
        #expect(result.switched && result.stayed == ["Notes"])
        #expect(try read(old.appendingPathComponent("Notes/Projekt.md")) == "# Vault note\n")
        #expect(!fm.fileExists(atPath: new.appendingPathComponent("Notes").path))
        #expect(try read(new.appendingPathComponent("Eigene/Notiz.md")) == "- mine\n")
        #expect(store.entries(for: nil).map(\.text) == ["Likes tea"])
    }

    @Test func aFailedMoveUndoesEverythingAndLeavesTheOldFolderWhole() throws {
        let home = try folder(), fm = FileManager.default
        defer { try? fm.removeItem(at: home) }
        let old = home.appendingPathComponent("old", isDirectory: true), new = home.appendingPathComponent("new", isDirectory: true)
        let store = MemoryStore(folder: old)
        try store.remember("Likes tea", project: nil, author: "Mira", source: MemorySource(user: true))
        try write("- mine\n", old.appendingPathComponent("Eigene/Notiz.md"))
        try write("- the vault's\n", new.appendingPathComponent("Eigene/Andere.md"))
        // The folder that should take the user's note cannot be written: nothing may move at all.
        let locked = new.appendingPathComponent("Eigene")
        try fm.setAttributes([.posixPermissions: 0o500], ofItemAtPath: locked.path)
        defer { try? fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: locked.path) }
        let result = store.move(to: new)
        #expect(!result.switched && store.folder == old)
        #expect(try read(old.appendingPathComponent("Eigene/Notiz.md")) == "- mine\n")
        #expect(store.entries(for: nil).map(\.text) == ["Likes tea"])
        // What had been written to the new folder before the failure is gone again.
        #expect(MemoryStore.markdown(in: new).map(\.lastPathComponent) == ["Andere.md"])
    }

    // MARK: 40 · a name can change in its capitals only

    @Test func aRenameThatOnlyChangesCapitalsWorks() async throws {
        let root = try folder(), fm = FileManager.default
        defer { try? fm.removeItem(at: root) }
        let vault = Vault(root: root)
        try write("- a note", root.appendingPathComponent("notiz.md"))
        try write("- other", root.appendingPathComponent("Andere.md"))
        try write("- inside", root.appendingPathComponent("projekte/Plan.md"))
        await vault.refresh()
        #expect(try vault.move("notiz.md", to: "Notiz.md") == "Notiz.md")
        #expect(try fm.contentsOfDirectory(atPath: root.path).filter { $0.hasSuffix(".md") }.sorted() == ["Andere.md", "Notiz.md"])
        #expect(try read(root.appendingPathComponent("Notiz.md")) == "- a note")
        try vault.move("projekte", to: "Projekte")
        #expect(try fm.contentsOfDirectory(atPath: root.path).contains("Projekte"))
        #expect(try read(root.appendingPathComponent("Projekte/Plan.md")) == "- inside")
        // Another note's name is still taken.
        #expect(throws: Vault.Failure.exists) { try vault.move("Notiz.md", to: "Andere.md") }
        #expect(throws: Vault.Failure.exists) { try vault.move("Notiz.md", to: "andere.md") }
    }
}
