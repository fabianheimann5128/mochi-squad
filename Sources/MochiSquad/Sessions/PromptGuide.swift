import Foundation
import MochiLink

/// Turns a question of an agent's program into plain words for people who never used an AI agent before.
/// The programs ask in their own technical English ("Quick safety check", "Bypass Permissions mode"). Known
/// questions get a short title, one or two calm sentences and clear answers; the original text stays available.
/// The sentences live in MochiLink (PromptWording): the Mac's card uses them in the Mac's language, and the phone
/// gets the kind and the answers' meaning (Approval.kind, Option.role) and words them in its own.
struct PromptGuide: Equatable {
    struct Choice: Equatable {
        let key: String
        let title: String
        let detail: String?
        /// The answer most people want; drawn as the main button.
        let primary: Bool
        /// For yes/no questions: true for yes, false for no (the phone's notification buttons use this).
        let allow: Bool?
        /// What the answer means, for the phone's own wording; nil where the title is the program's own words.
        var role: AnswerRole? = nil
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
    /// Which of the known questions it is.
    var kind: PromptKind = .question
    /// For a folder question: the folder as the program names it.
    var folder: String? = nil
    /// For an everyday approval: what will happen, in plain words (nil when the program's screen is not one we know).
    /// The Mac's card leads with it and shows the program's own text only on request. Title and text above stay the
    /// shared wording the phone and messengers use (PromptWording), until the phone words summaries itself.
    var summary: ApprovalSummary? = nil

    static func explain(_ ask: ClientPrompt, name: String) -> PromptGuide {
        let context = ask.context.joined(separator: "\n")
        let lowerContext = context.lowercased()
        func key(where match: (String) -> Bool) -> String? { ask.options.first { match($0.label.lowercased()) }?.key }
        func title(_ kind: PromptKind) -> String { PromptWording.title(kind, agent: name, t) }
        func answer(_ key: String, _ role: AnswerRole, primary: Bool, allow: Bool?) -> Choice {
            Choice(key: key, title: PromptWording.answer(role, t), detail: nil, primary: primary, allow: allow, role: role)
        }

        // "Do you trust the files in this folder?" — asked once per folder.
        if let yes = key(where: { !$0.hasPrefix("no") && ($0.contains("trust this folder") || $0.contains("trust the files")) }),
           let no = key(where: { $0.hasPrefix("no") }), yes != no {
            let path = ask.context.first { $0.hasPrefix("/") || $0.hasPrefix("~/") }
            return PromptGuide(
                symbol: "folder.badge.questionmark", title: title(.folder),
                text: PromptWording.text(.folder, agent: name, folder: path.map { URL(fileURLWithPath: $0).lastPathComponent }, t),
                tone: .calm, original: context, showOriginal: false,
                choices: [answer(yes, .workHere, primary: true, allow: true), answer(no, .no, primary: false, allow: false)],
                permission: true, kind: .folder, folder: path)
        }

        // Full access without questions: the program wants this confirmed once.
        if lowerContext.contains("bypass permissions") || lowerContext.contains("dangerously"),
           let yes = key(where: { $0.hasPrefix("yes") }), let no = key(where: { $0.hasPrefix("no") }), yes != no {
            return PromptGuide(
                symbol: "bolt.shield.fill", title: title(.fullAccess), text: PromptWording.text(.fullAccess, agent: name, t),
                tone: .caution, original: context, showOriginal: false,
                choices: [answer(yes, .giveFullAccess, primary: false, allow: true), answer(no, .no, primary: true, allow: false)],
                permission: true, kind: .fullAccess)
        }

        // Notices that only wait for Return.
        if ask.options.map(\.key) == [TerminalPromptScanner.continueKey] {
            if lowerContext.contains("security notes") || lowerContext.contains("can make mistakes") {
                return PromptGuide(
                    symbol: "info.circle.fill", title: title(.securityNotes), text: PromptWording.text(.securityNotes, agent: name, t),
                    tone: .calm, original: context, showOriginal: false,
                    choices: [answer(TerminalPromptScanner.continueKey, .gotIt, primary: true, allow: nil)],
                    permission: false, kind: .securityNotes)
            }
            return PromptGuide(
                symbol: "info.circle.fill", title: title(.notice), text: PromptWording.text(.notice, agent: name, t),
                tone: .calm, original: context, showOriginal: true,
                choices: [answer(TerminalPromptScanner.continueKey, .carryOn, primary: true, allow: nil)],
                permission: false, kind: .notice)
        }

        // Everyday approvals: a command, a file change, a web request.
        if PromptCard.isPermission(ask.options.map(\.label)) {
            let choices = ask.options.map { option -> Choice in
                let words = PromptCard.wording(option.label)
                let lower = option.label.lowercased()
                let allow: Bool? = ["yes", "yes, proceed", "allow"].contains(lower) ? true
                    : (lower == "no" || lower == "deny" || lower.hasPrefix("no,") || lower.hasPrefix("no ")) ? false : nil
                return Choice(key: option.key, title: words.title, detail: words.detail, primary: option.key == ask.options.first?.key,
                              allow: allow, role: PromptWording.approvalRole(option.label)?.role)
            }
            let summary = ApprovalSummary.make(ask.context, agent: name)
            return PromptGuide(
                symbol: summary.map(Self.symbol) ?? "hand.raised.fill", title: title(.approval),
                text: PromptWording.text(.approval, agent: name, t),
                tone: summary?.caution == true ? .caution : .calm, original: context.isEmpty ? nil : context, showOriginal: true,
                choices: choices, permission: true, kind: .approval, summary: summary)
        }

        // Any other choice of the program, in its own words.
        let marked = ask.marked.map { "pos:\($0)" }
        return PromptGuide(
            symbol: "questionmark.bubble.fill", title: title(.question), text: PromptWording.text(.question, agent: name, t),
            tone: .calm, original: context.isEmpty ? nil : context, showOriginal: true,
            choices: ask.options.map { .init(key: $0.key, title: $0.label, detail: nil, primary: $0.key == (marked ?? "1"), allow: nil) },
            permission: false, kind: .question)
    }

    private static func symbol(_ summary: ApprovalSummary) -> String {
        if summary.effect == .deletes { return "trash.fill" }
        if summary.effect == .admin { return "exclamationmark.shield.fill" }
        switch summary.action {
        case .command: return summary.effect == .reads ? "eye.fill" : summary.effect == .online ? "globe" : "terminal.fill"
        case .editFile: return "pencil"
        case .createFile: return "doc.badge.plus"
        case .readFile: return "doc.text.magnifyingglass"
        case .fetch: return "globe"
        case .search: return "magnifyingglass"
        case .tool: return "puzzlepiece.extension.fill"
        }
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

    /// The program's own suggestions about itself, not about the task ("Try the new fullscreen renderer?", "How is
    /// Claude doing this session?"): declined by the app for every agent, so they never look like a question of the
    /// agent's. Recognised narrowly, by their own words; the key that declines, or nil.
    static func programNag(_ ask: ClientPrompt) -> String? {
        let labels = ask.options.map { ($0.key, $0.label.lowercased()) }
        let context = ask.context.joined(separator: "\n").lowercased()
        if context.contains("fullscreen renderer") || context.contains("full-screen renderer") || context.contains("new renderer") {
            return labels.first(where: { $0.1 == "not now" || $0.1 == "no" || $0.1.hasPrefix("no,") })?.0
        }
        if context.contains("how is claude doing") || context.contains("rate this session") {
            return labels.first(where: { $0.1 == "dismiss" || $0.1.hasPrefix("skip") })?.0
        }
        return nil
    }

    /// Screens that need no decision at all and are answered by the app: the colour scheme on the program's first start.
    static func answersItself(_ screen: String) -> Bool {
        let lower = screen.lowercased()
        return lower.contains("choose the text style") && lower.contains("/theme")
    }
}
