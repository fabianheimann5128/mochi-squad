import Foundation

/// Interface language. Until the user picks one, it follows the Mac: German if the Mac's first language is German
/// (Germany, Austria, Switzerland and everywhere else), English for every other language.
/// Agents are not bound to it: they answer in the language they are addressed in.
enum Language: String, Codable, CaseIterable, Identifiable {
    case en, de
    var id: String { rawValue }
    var title: String { self == .en ? "English" : "Deutsch" }
    /// Locale for dates and for speech recognition.
    var locale: Locale { Locale(identifier: self == .en ? "en_US" : "de_DE") }

    /// The language the system asks for: German for any German, English for everything else.
    static func system(_ preferred: [String] = Locale.preferredLanguages) -> Language {
        (preferred.first ?? "en").lowercased().hasPrefix("de") ? .de : .en
    }
}

enum L10n {
    /// Set at launch and whenever the user switches language. Views are rebuilt on change (see RootView).
    /// A write inside a scope (a test that set its own language) changes nothing: the task reads its scoped language
    /// anyway, and the shared value must not move under the tests that run beside it.
    static var language: Language {
        get { scoped ?? global }
        set { if scoped == nil { global = newValue } }
    }
    nonisolated(unsafe) private static var global = Language.en
    /// A language for one task only (tests run in parallel: one test's language must not reach another's).
    @TaskLocal static var scoped: Language?
}

/// Picks the text for the current interface language. Both versions sit next to each other at the call site,
/// so a missing translation cannot happen and no key can drift from its text.
func t(_ en: String, _ de: String) -> String { L10n.language == .en ? en : de }
