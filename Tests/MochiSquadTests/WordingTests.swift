import Foundation
import Testing
@testable import MochiSquad

/// One set of words in the interface (launch audit, wave 2): the user talks to "Mochi", who starts "helpers";
/// "permanent agents" live under Tools; the store is the "Mochi Store", the board a "whiteboard", and what rests
/// is "archived". These tests keep the old words from coming back.
@MainActor @Suite struct WordingTests {
    private static let sources = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().appendingPathComponent("Sources", isDirectory: true)

    /// Onboarding.swift is being rewritten on its own branch and brings its own words; remove it from here once merged.
    private static let rewrittenElsewhere: Set<String> = ["Onboarding.swift"]

    /// Every user-facing text: the English and German string of each `t(…)` call in Sources/, by file.
    private static func userTexts() throws -> [(file: String, text: String)] {
        let files = FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil)?
            .compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" } ?? []
        #expect(files.count > 50, "Sources/ was not found")
        var texts = [(file: String, text: String)]()
        for file in files where !rewrittenElsewhere.contains(file.lastPathComponent) {
            let source = try String(contentsOf: file, encoding: .utf8)
            texts += TextScan.translated(in: source).map { (file.lastPathComponent, $0) }
        }
        return texts
    }

    @Test func theScanFindsBothLanguagesAndLeavesCodeOut() {
        let source = #"""
        let a = t("Hello \(coordinator.name)", "Hallo \(names.first ?? "dein Mochi")")
        let b = agents.coordinator(in: project); let c = format("x")
        Text(t("Line one,
               "Zeile")) // a broken literal ends at the line
        """#
        let found = TextScan.translated(in: source)
        #expect(found.contains("Hello ") && found.contains("Hallo "))
        #expect(!found.contains { $0.contains("coordinator") }, "code inside \\( ) is not text")
        #expect(!found.contains("x"), "only t(…) is read")
    }

    @Test func noTextSaysCoordinator() throws {
        let texts = try Self.userTexts()
        #expect(texts.count > 2000)
        let old = texts.filter { $0.text.lowercased().contains("coordinator") || $0.text.lowercased().contains("koordinator") }
        #expect(old.isEmpty, "Say “Mochi” instead: \(old.map { "\($0.file): \($0.text)" })")
    }

    @Test func oneWordForStoreWhiteboardAndArchive() throws {
        let texts = try Self.userTexts()
        for word in ["Marketplace", "Tafel", "Put away", "Abgelegte Agenten", "App-Bundle", "app bundle", "LaunchAgents", "npm "] {
            let hits = texts.filter { $0.text.contains(word) }
            #expect(hits.isEmpty, "“\(word)”: \(hits.map { "\($0.file): \($0.text)" })")
        }
    }

    @Test func theWizardCreatesAnAgentNotAnotherMochi() throws {
        let wizard = try String(contentsOf: Self.sources.appendingPathComponent("MochiSquad/UI/AgentWizard.swift"), encoding: .utf8)
        let texts = TextScan.translated(in: wizard)
        #expect(texts.contains("Create agent") && texts.contains("Agent anlegen"))
        #expect(!texts.contains { $0.contains("your Mochi be called") || $0.contains("Mochi anlegen") || $0.contains("dein Mochi heißen") })
    }

    @Test func tooManyRunningSaysWhatToDoWithoutSeveralMochis() {
        for language in [Language.en, .de] {
            L10n.$scoped.withValue(language) {
                let text = SessionError.tooMany.localizedDescription
                #expect(!text.contains("Mochis"))
                #expect(text.contains(language == .en ? "Running tasks" : "Laufende Aufgaben"))
            }
        }
    }

    @Test(.language(.en)) func theTourNamesTheButtonItLights() {
        #expect(TourStep.skills.title() == Store.name)
        #expect(Glossary.entries.first { $0.key == "marketplace" }?.word == Store.name)
    }

    @Test func oneResultIsSingular() {
        L10n.$scoped.withValue(.en) {
            #expect(Glossary.resultLine(1) == "1 result")
            #expect(Glossary.resultLine(3) == "3 results")
            #expect(Glossary.resultLine(0).hasPrefix("Nothing found"))
        }
        L10n.$scoped.withValue(.de) { #expect(Glossary.resultLine(1) == "1 Treffer") }
    }

    @Test func aBookingTypedInSaysWhoInWords() {
        var entry = FinanceEntry(title: "Coffee", amount: 0, date: Date())
        #expect(entry.viaText == "–")
        entry.via = FinanceEntry.byHand
        L10n.$scoped.withValue(.en) { #expect(entry.viaText == "Entered by you") }
        L10n.$scoped.withValue(.de) { #expect(entry.viaText == "Von dir") }
        entry.via = "Mochi"
        #expect(entry.viaText == "Mochi")
    }

    /// Helpers come and go with Mochi's work: they alone do not bring up the squad chat with @mentions.
    @Test func theSquadChatIsForPermanentAgents() {
        let mochi = Agent(name: "Mochi", job: "", project: "/tmp/squad", isCoordinator: true)
        var helper = Agent(name: "Ida", job: "Research", project: "/tmp/squad")
        helper.helper = true
        let permanent = Agent(name: "Lena", job: "Copywriter", project: "/tmp/squad")
        #expect(!Sidebar.showsSquadChat([mochi], ideaWaiting: false))
        #expect(!Sidebar.showsSquadChat([mochi, helper], ideaWaiting: false))
        #expect(Sidebar.showsSquadChat([mochi, helper, permanent], ideaWaiting: false))
        #expect(Sidebar.showsSquadChat([mochi], ideaWaiting: true), "an idea waiting there keeps it reachable")
    }
}

/// Reads the string literals of `t(…)` calls from Swift source, without the code inside `\( … )`.
enum TextScan {
    static func translated(in source: String) -> [String] {
        let chars = Array(source)
        var found = [String]()
        var index = 0
        while index < chars.count - 1 {
            defer { index += 1 }
            guard chars[index] == "t", chars[index + 1] == "(" else { continue }
            if index > 0, chars[index - 1].isLetter || chars[index - 1].isNumber || chars[index - 1] == "_" || chars[index - 1] == "." { continue }
            var cursor = index + 2
            // The English and the German string.
            for argument in 0..<2 {
                while cursor < chars.count, chars[cursor].isWhitespace { cursor += 1 }
                if argument == 1 {
                    guard cursor < chars.count, chars[cursor] == "," else { break }
                    cursor += 1
                    while cursor < chars.count, chars[cursor].isWhitespace { cursor += 1 }
                }
                guard cursor < chars.count, chars[cursor] == "\"" else { break }
                let (text, end) = literal(chars, from: cursor)
                found.append(text)
                cursor = end
            }
        }
        return found
    }

    /// The text of the one-line literal starting at `start` (its quote), and the index after it.
    private static func literal(_ chars: [Character], from start: Int) -> (String, Int) {
        var text = ""
        var cursor = start + 1
        while cursor < chars.count {
            let char = chars[cursor]
            if char == "\"" || char == "\n" { return (text, cursor + 1) }
            if char == "\\", cursor + 1 < chars.count {
                if chars[cursor + 1] == "(" {
                    cursor = interpolationEnd(chars, from: cursor + 2)
                    continue
                }
                cursor += 2
                continue
            }
            text.append(char)
            cursor += 1
        }
        return (text, cursor)
    }

    /// The index after the `)` that closes an interpolation; strings inside it are skipped whole.
    private static func interpolationEnd(_ chars: [Character], from start: Int) -> Int {
        var depth = 1
        var cursor = start
        while cursor < chars.count, depth > 0 {
            switch chars[cursor] {
            case "(": depth += 1; cursor += 1
            case ")": depth -= 1; cursor += 1
            case "\"": cursor = literal(chars, from: cursor).1
            case "\n": return cursor
            default: cursor += 1
            }
        }
        return cursor
    }
}
