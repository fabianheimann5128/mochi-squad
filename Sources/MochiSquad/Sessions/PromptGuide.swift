import Foundation

/// Turns a question of an agent's program into plain words for people who never used an AI agent before.
/// The programs ask in their own technical English ("Quick safety check", "Bypass Permissions mode"). Known
/// questions get a short title, one or two calm sentences and clear answers; the original text stays available.
/// The same wording goes to the Mac's card and to the phone.
struct PromptGuide: Equatable {
    struct Choice: Equatable {
        let key: String
        let title: String
        let detail: String?
        /// The answer most people want; drawn as the main button.
        let primary: Bool
        /// For yes/no questions: true for yes, false for no (the phone's notification buttons use this).
        let allow: Bool?
    }

    /// calm: an everyday question. caution: a decision with real consequences, drawn with a warm warning colour.
    enum Tone { case calm, caution }

    let symbol: String
    let title: String
    let text: String
    let tone: Tone
    /// The program's own words, shown on request ("Show original"); nil when the text above says it all.
    let original: String?
    /// Whether the original is the thing to decide on (a command, a file change): then it is shown right away.
    let showOriginal: Bool
    let choices: [Choice]
    /// True for yes/no approvals (also on the phone).
    let permission: Bool

    static func explain(_ ask: ClientPrompt, name: String) -> PromptGuide {
        let context = ask.context.joined(separator: "\n")
        let lowerContext = context.lowercased()
        func key(where match: (String) -> Bool) -> String? { ask.options.first { match($0.label.lowercased()) }?.key }

        // "Do you trust the files in this folder?" — asked once per folder.
        if let yes = key(where: { !$0.hasPrefix("no") && ($0.contains("trust this folder") || $0.contains("trust the files")) }),
           let no = key(where: { $0.hasPrefix("no") }), yes != no {
            let folder = ask.context.first { $0.hasPrefix("/") || $0.hasPrefix("~/") }.map { URL(fileURLWithPath: $0).lastPathComponent }
            return PromptGuide(
                symbol: "folder.badge.questionmark",
                title: t("May \(name) work in this folder?", "Darf \(name) in diesem Ordner arbeiten?"),
                text: folder.map {
                    t("\(name) wants to read and change files in “\($0)”. Say yes if this is your squad's folder and you know what is in it.",
                      "\(name) möchte Dateien in „\($0)“ lesen und ändern. Sag Ja, wenn das der Ordner deines Squads ist und du weißt, was darin liegt.")
                } ?? t("\(name) wants to read and change files in this folder. Say yes if it is your squad's folder.",
                       "\(name) möchte Dateien in diesem Ordner lesen und ändern. Sag Ja, wenn das der Ordner deines Squads ist."),
                tone: .calm, original: context, showOriginal: false,
                choices: [.init(key: yes, title: t("Yes, work here", "Ja, hier arbeiten"), detail: nil, primary: true, allow: true),
                          .init(key: no, title: t("No", "Nein"), detail: nil, primary: false, allow: false)],
                permission: true)
        }

        // Full access without questions: the program wants this confirmed once.
        if lowerContext.contains("bypass permissions") || lowerContext.contains("dangerously"),
           let yes = key(where: { $0.hasPrefix("yes") }), let no = key(where: { $0.hasPrefix("no") }), yes != no {
            return PromptGuide(
                symbol: "bolt.shield.fill",
                title: t("Give \(name) full access?", "\(name) Vollzugriff geben?"),
                text: t("You chose full access for \(name) in its settings. It will then change files and run commands without asking you first. If you are unsure, say no and choose “Edit in the folder” instead.",
                        "Du hast für \(name) in den Einstellungen Vollzugriff gewählt. Dann ändert \(name) Dateien und führt Befehle aus, ohne vorher zu fragen. Wenn du unsicher bist, sag Nein und wähle stattdessen „Im Ordner ändern“."),
                tone: .caution, original: context, showOriginal: false,
                choices: [.init(key: yes, title: t("Yes, full access", "Ja, Vollzugriff"), detail: nil, primary: false, allow: true),
                          .init(key: no, title: t("No", "Nein"), detail: nil, primary: true, allow: false)],
                permission: true)
        }

        // Notices that only wait for Return.
        if ask.options.map(\.key) == [TerminalPromptScanner.continueKey] {
            if lowerContext.contains("security notes") || lowerContext.contains("can make mistakes") {
                return PromptGuide(
                    symbol: "info.circle.fill",
                    title: t("Good to know", "Gut zu wissen"),
                    text: t("AI agents can make mistakes, so have a look at what they did, especially before you use it. And only let them work with files you trust.",
                            "KI-Agenten können Fehler machen. Schau dir darum an, was sie gemacht haben, vor allem bevor du es benutzt. Und lass sie nur mit Dateien arbeiten, denen du vertraust."),
                    tone: .calm, original: context, showOriginal: false,
                    choices: [.init(key: TerminalPromptScanner.continueKey, title: t("Got it", "Verstanden"), detail: nil, primary: true, allow: nil)],
                    permission: false)
            }
            return PromptGuide(
                symbol: "info.circle.fill",
                title: t("A note from \(name)'s program", "Ein Hinweis von \(name)s Programm"),
                text: t("Read it and continue, then \(name) carries on.", "Lies ihn kurz und mach weiter, dann arbeitet \(name) weiter."),
                tone: .calm, original: context, showOriginal: true,
                choices: [.init(key: TerminalPromptScanner.continueKey, title: t("Continue", "Weiter"), detail: nil, primary: true, allow: nil)],
                permission: false)
        }

        // Everyday approvals: a command, a file change, a web request.
        if PromptCard.isPermission(ask.options.map(\.label)) {
            let choices = ask.options.map { option -> Choice in
                let words = PromptCard.wording(option.label)
                let lower = option.label.lowercased()
                let allow: Bool? = ["yes", "yes, proceed", "allow"].contains(lower) ? true
                    : (lower == "no" || lower == "deny" || lower.hasPrefix("no,") || lower.hasPrefix("no ")) ? false : nil
                return Choice(key: option.key, title: words.title, detail: words.detail, primary: option.key == ask.options.first?.key, allow: allow)
            }
            return PromptGuide(
                symbol: "hand.raised.fill",
                title: t("\(name) asks before going on", "\(name) fragt, bevor es weitergeht"),
                text: t("This is what \(name) wants to do. Allow it if it looks right to you.",
                        "Das möchte \(name) als Nächstes tun. Erlaube es, wenn es für dich passt."),
                tone: .calm, original: context.isEmpty ? nil : context, showOriginal: true, choices: choices, permission: true)
        }

        // Any other choice of the program, in its own words.
        let marked = ask.marked.map { "pos:\($0)" }
        return PromptGuide(
            symbol: "questionmark.bubble.fill",
            title: t("\(name) has a question", "\(name) hat eine Rückfrage"),
            text: t("Choose the answer that fits.", "Wähle die Antwort, die passt."),
            tone: .calm, original: context.isEmpty ? nil : context, showOriginal: true,
            choices: ask.options.map { .init(key: $0.key, title: $0.label, detail: nil, primary: $0.key == (marked ?? "1"), allow: nil) },
            permission: false)
    }

    /// For an agent with full access the user has decided already, in its settings, that it works without asking. That
    /// decision covers only what the programs ask once at their start: trusting the folder or its hooks, the warning
    /// about running without permissions, and the security notes. Those are recognised narrowly, by their own words;
    /// the key that says yes, or nil for anything else. Ordinary approvals are not expected at all with full access
    /// (Claude runs with bypassPermissions, Codex never asks), so one that does show up, or any other question (a
    /// payment, a deletion, a choice), goes to the user.
    static func fullAccessAnswer(_ ask: ClientPrompt) -> String? {
        let labels = ask.options.map { ($0.key, $0.label.lowercased()) }
        let context = ask.context.joined(separator: "\n").lowercased()
        // Return only for the start's security notes.
        if ask.options.map(\.key) == [TerminalPromptScanner.continueKey] {
            return context.contains("security notes") ? TerminalPromptScanner.continueKey : nil
        }
        guard (2...3).contains(labels.count) else { return nil }
        // Codex: "Trust this folder?" with "Trust and continue".
        if context.contains("trust this folder") || context.contains("do you trust"),
           let trust = labels.first(where: { $0.1 == "trust and continue" || $0.1.hasPrefix("yes, continue") }) { return trust.0 }
        // Codex: the project's hooks, "Trust all and continue".
        if labels.contains(where: { $0.1.contains("hooks") }) || context.contains("hooks"),
           let trust = labels.first(where: { $0.1 == "trust all and continue" }) { return trust.0 }
        // Claude Code: "Yes, I trust this folder" / "No, exit".
        let exit = labels.contains { $0.1 == "no, exit" || $0.1 == "no" }
        if exit, let trust = labels.first(where: { $0.1 == "yes, i trust this folder" || ($0.1 == "yes, proceed" && context.contains("trust the files")) }) {
            return trust.0
        }
        // Claude Code: the warning before Bypass Permissions mode.
        if exit, context.contains("bypass permissions mode"), let accept = labels.first(where: { $0.1 == "yes, i accept" }) { return accept.0 }
        return nil
    }

    /// Screens that need no decision at all and are answered by the app: the colour scheme on the program's first start.
    static func answersItself(_ screen: String) -> Bool {
        let lower = screen.lowercased()
        return lower.contains("choose the text style") && lower.contains("/theme")
    }
}
