import Testing
@testable import MochiSquad

/// The documentation page: every word has a short sentence, steps, and neighbours that exist.
@MainActor @Suite struct DocumentationTests {
    @Test func everyWordIsShortHasStepsAndKnownNeighbours() {
        for language in [Language.en, .de] {
            L10n.$scoped.withValue(language) {
                let keys = Set(Glossary.entries.map(\.key))
                #expect(keys.count == Glossary.entries.count)
                for entry in Glossary.entries {
                    #expect(entry.text.count < 90, "\(entry.word): the sentence under the title is too long")
                    #expect(!entry.about.isEmpty && entry.about.count < 320, "\(entry.word) about")
                    #expect(!entry.steps.isEmpty && entry.steps.allSatisfy { $0.count < 140 }, "\(entry.word) steps")
                    #expect(entry.related.allSatisfy { keys.contains($0) && $0 != entry.key }, "\(entry.word) related")
                }
            }
        }
    }
}
