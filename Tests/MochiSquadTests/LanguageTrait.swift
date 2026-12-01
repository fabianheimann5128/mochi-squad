import Testing
@testable import MochiSquad

/// Runs a test (or every test of a suite) in one interface language, set for its task only with
/// `L10n.$scoped.withValue`. Tests run in parallel and the app's language is one shared value: a test that expects
/// English words must say so, or a test beside it that switches the language (a settings store on a German Mac)
/// changes them under it.
struct InterfaceLanguage: TestTrait, SuiteTrait, TestScoping {
    let language: Language
    var isRecursive: Bool { true }

    func provideScope(for test: Test, testCase: Test.Case?, performing function: @Sendable () async throws -> Void) async throws {
        try await L10n.$scoped.withValue(language) { try await function() }
    }
}

extension Trait where Self == InterfaceLanguage {
    /// `@Test(.language(.en))`: the test reads its texts in English, whatever other tests do meanwhile.
    static func language(_ language: Language) -> Self { InterfaceLanguage(language: language) }
}
