import Foundation

/// The kinds of program questions the Mac recognises (PromptGuide.explain), as they travel to the phone in
/// `Approval.kind`. The phone words a known kind in its own language; an unknown one (from a newer Mac) or none (from
/// an older Mac) falls back to the Mac's `title` and `explanation`.
public enum PromptKind: String, Sendable, CaseIterable {
    /// "Do you trust the files in this folder?" (`Approval.folder` holds the path).
    case folder
    /// The program's own confirmation of full access without questions.
    case fullAccess
    /// The start's security notes, answered with Return.
    case securityNotes
    /// Any other note that only waits for Return.
    case notice
    /// An everyday approval: a command, a file change, a web request.
    case approval
    /// Any other choice of the program; its answers stay in the program's words.
    case question
}

/// What an answer means, as it travels in `Approval.Option.role`: the phone labels a known role itself and shows the
/// option's `title` (the Mac's wording) for anything else.
public enum AnswerRole: String, Sendable, CaseIterable {
    case allow, deny, allowAndDontAsk, allowForSession, allowAutoEdits, allowManualEdits
    case workHere, no, giveFullAccess, gotIt, carryOn
    /// The coordinator's suggestions.
    case doIt, later
}

/// The plain words for each kind and role, in English and German. Both apps pass their own `t`, so the Mac words a
/// question in its language and the phone in its own, from the same sentences.
public enum PromptWording {
    public typealias Translate = (_ en: String, _ de: String) -> String

    public static func title(_ kind: PromptKind, agent name: String, _ t: Translate) -> String {
        switch kind {
        case .folder: return t("May \(name) work in this folder?", "Darf \(name) in diesem Ordner arbeiten?")
        case .fullAccess: return t("Give \(name) full access?", "\(name) Vollzugriff geben?")
        case .securityNotes: return t("Good to know", "Gut zu wissen")
        case .notice: return t("A note from \(name)'s program", "Ein Hinweis von \(name)s Programm")
        case .approval: return t("\(name) asks before going on", "\(name) fragt, bevor es weitergeht")
        case .question: return t("\(name) has a question", "\(name) hat eine Rückfrage")
        }
    }

    /// `folder`: the folder's name for a folder question (its last part; the phone shows the whole path besides).
    public static func text(_ kind: PromptKind, agent name: String, folder: String? = nil, _ t: Translate) -> String {
        switch kind {
        case .folder:
            guard let folder else {
                return t("\(name) wants to read and change files in this folder. Say yes if it is your squad's folder.",
                         "\(name) möchte Dateien in diesem Ordner lesen und ändern. Sag Ja, wenn das der Ordner deines Squads ist.")
            }
            return t("\(name) wants to read and change files in “\(folder)”. Say yes if this is your squad's folder and you know what is in it.",
                     "\(name) möchte Dateien in „\(folder)“ lesen und ändern. Sag Ja, wenn das der Ordner deines Squads ist und du weißt, was darin liegt.")
        case .fullAccess:
            return t("You chose full access for \(name) in its settings. It will then change files and run commands without asking you first. If you are unsure, say no and choose “Work in its folder” instead.",
                     "Du hast für \(name) in den Einstellungen Vollzugriff gewählt. Dann ändert \(name) Dateien und führt Befehle aus, ohne vorher zu fragen. Wenn du unsicher bist, sag Nein und wähle stattdessen „Im Squad-Ordner arbeiten“.")
        case .securityNotes:
            return t("AI agents can make mistakes, so have a look at what they did, especially before you use it. And only let them work with files you trust.",
                     "KI-Agenten können Fehler machen. Schau dir darum an, was sie gemacht haben, vor allem bevor du es benutzt. Und lass sie nur mit Dateien arbeiten, denen du vertraust.")
        case .notice: return t("Read it and continue, then \(name) carries on.", "Lies ihn kurz und mach weiter, dann arbeitet \(name) weiter.")
        case .approval:
            return t("This is what \(name) wants to do. Allow it if it looks right to you.",
                     "Das möchte \(name) als Nächstes tun. Erlaube es, wenn es für dich passt.")
        case .question: return t("Choose the answer that fits.", "Wähle die Antwort, die passt.")
        }
    }

    public static func answer(_ role: AnswerRole, _ t: Translate) -> String {
        switch role {
        case .allow: return t("Allow", "Erlauben")
        case .deny: return t("Deny", "Ablehnen")
        case .allowAndDontAsk: return t("Allow and don't ask again", "Erlauben und nicht mehr fragen")
        case .allowForSession: return t("Always allow for this session", "Für diese Sitzung immer erlauben")
        case .allowAutoEdits: return t("Allow, accept further edits automatically", "Erlauben, weitere Änderungen automatisch")
        case .allowManualEdits: return t("Allow, confirm edits one by one", "Erlauben, Änderungen einzeln bestätigen")
        case .workHere: return t("Yes, work here", "Ja, hier arbeiten")
        case .no: return t("No", "Nein")
        case .giveFullAccess: return t("Yes, full access", "Ja, Vollzugriff")
        case .gotIt: return t("Got it", "Verstanden")
        case .carryOn: return t("Continue", "Weiter")
        case .doIt: return t("Do it", "Mach")
        case .later: return t("Later", "Später")
        }
    }

    /// What an answer of an everyday approval means, from the program's label (Claude Code's and Codex's wording), and
    /// whether the label says more than the plain words (then it is shown small below them). Nil: no known meaning,
    /// the label is shown as it is. An answer that says how long it holds counts as known only where that is clear
    /// ("… during this session"); any other scope ("all future runs") keeps the program's words as the label, so a
    /// lasting permission is never called one for this session.
    public static func approvalRole(_ label: String) -> (role: AnswerRole, showLabel: Bool)? {
        let lower = label.lowercased().trimmingCharacters(in: .whitespaces)
        if lower == "yes" || lower == "yes, proceed" || lower == "allow" { return (.allow, false) }
        if lower == "no" || lower.hasPrefix("no,") || lower.hasPrefix("no ") || lower == "deny" { return (.deny, !(lower == "no" || lower == "deny")) }
        if lower.hasPrefix("yes, and don't ask again") || lower.hasPrefix("yes, and dont ask again") { return (.allowAndDontAsk, true) }
        if lower.hasPrefix("yes, allow all") || lower.hasPrefix("yes, and allow") {
            return lower.range(of: #"\b(this|the current) session\b"#, options: .regularExpression) != nil ? (.allowForSession, true) : nil
        }
        if lower.hasPrefix("yes, and auto-accept") { return (.allowAutoEdits, true) }
        if lower.hasPrefix("yes, and manually") { return (.allowManualEdits, true) }
        // A plain yes with more words ("Yes, proceed (y)"): "Allow", the words below. Words about a scope make it no
        // plain yes any more.
        if lower.hasPrefix("yes") {
            let scope = #"\b(all|always|every|everything|future|forever|permanently|remember|session|again|don['’]?t ask)\b"#
            return lower.range(of: scope, options: .regularExpression) == nil ? (.allow, true) : nil
        }
        return nil
    }
}

public extension Approval {
    /// The recognised kind, if the Mac sent one this phone knows.
    var promptKind: PromptKind? { kind.flatMap(PromptKind.init(rawValue:)) }

    /// The question as the phone shows it, in the language of `t`, for every kind it knows; for an unknown kind (a
    /// newer Mac) or none (an older Mac) the Mac's wording.
    func headline(_ t: PromptWording.Translate) -> String {
        if isIdea { return t("\(agent) has an idea", "\(agent) hat eine Idee") }
        if let kind = promptKind { return PromptWording.title(kind, agent: agent, t) }
        return title ?? (permission ? t("\(agent) needs your permission", "\(agent) braucht deine Erlaubnis")
                                    : t("\(agent) has a question", "\(agent) hat eine Rückfrage"))
    }

    /// What is decided on, as the phone shows it: a suggestion framed in the language of `t` (its task word for word),
    /// anything else as the Mac sent it.
    func shownContext(_ t: PromptWording.Translate) -> String {
        guard isIdea, let ideaParts else { return context }
        return ideaParts.context(t)
    }

    func subline(_ t: PromptWording.Translate) -> String {
        if isIdea { return t("Nothing happens until you say yes.", "Es passiert nichts, bis du Ja sagst.") }
        // The Mac sends the folder's path whenever the program names one; the card shows it whole besides.
        if let kind = promptKind { return PromptWording.text(kind, agent: agent, folder: folder.map { URL(fileURLWithPath: $0).lastPathComponent }, t) }
        return explanation ?? (permission ? t("Read what is planned, then decide.", "Lies kurz, was geplant ist, und entscheide.")
                                          : t("Choose an answer.", "Wähle eine Antwort."))
    }
}

public extension Approval.Option {
    /// The answer's meaning, if the Mac sent one this phone knows.
    var answerRole: AnswerRole? { role.flatMap(AnswerRole.init(rawValue:)) }

    /// The answer in the language of `t` where its meaning is known; otherwise the Mac's (or the program's) words.
    /// An older Mac called every "Yes, allow all …" an allow for this session: where the program's own words (the
    /// detail) do not say so, they are the label.
    func label(_ t: PromptWording.Translate) -> String {
        guard let role = answerRole else { return title }
        if role == .allowForSession, let detail, PromptWording.approvalRole(detail)?.role != .allowForSession { return detail }
        return PromptWording.answer(role, t)
    }
}
