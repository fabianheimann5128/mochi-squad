import Foundation

/// A notice of the app itself (not the words of an agent or its program), as it travels in `ChatLine.word`: what it
/// says, as a key with its values. Both apps word it with their own `t`, from the same sentences, so a German Mac
/// and an English iPhone each show it in their own language. `ChatLine.text` keeps the Mac's sentence for older
/// phones and for a key this phone does not know yet.
public struct NoticeWord: Codable, Equatable, Sendable {
    public let key: String
    public let values: [String]
    public init(_ key: NoticeKey, _ values: [String] = []) { self.key = key.rawValue; self.values = values }
    public var notice: NoticeKey? { NoticeKey(rawValue: key) }
}

/// The app's own notices that reach the phone.
public enum NoticeKey: String, Sendable, CaseIterable {
    /// An answer from the phone went in: agent, the answer as the Mac shows it, and its AnswerRole (may be empty).
    case answeredFromPhone
    case suggestionNotOpen, questionNotOpen, questionChanged, questionTooLong
    /// The coordinator waits for a sign-in on the Mac: its name.
    case signInFirst
    case routineNotSavedOtherSquad
    /// The routine's task is too long: the limit.
    case routineTooLong
    case routineNotStartable
    /// A message written to another squad than the Mac's current one: the current squad's folder name.
    case otherSquad
    case notSetUp
    /// A message that waited when the Mac stopped and is too old now: its start.
    case tooOldAfterRestart
    /// The Mac could not save the message, so it did nothing with it.
    case notSaved
    /// A newer phone's message without a squad: not passed on.
    case unbound
    /// The user's answer to a suggestion: "yes" with its text, "later", "no" with the coordinator's name; the
    /// second value is "phone" when it came from the phone.
    case ideaAccepted, ideaLater, ideaDeclined
    /// A file the phone asked for could not be sent: its name. Second value "large" when it is over the limit.
    case fileNotSent
    /// Photos or files from the phone did not all arrive in time: how many arrived, how many were announced.
    case filesMissing
}

public enum NoticeWording {
    public typealias Translate = PromptWording.Translate

    /// The notice in the language of `t`; nil for a key or values this app does not know.
    public static func text(_ word: NoticeWord, _ t: Translate) -> String? {
        guard let key = word.notice else { return nil }
        let v = word.values
        func value(_ index: Int) -> String? { index < v.count ? v[index] : nil }
        switch key {
        case .answeredFromPhone:
            guard let agent = value(0), let shown = value(1) else { return nil }
            let answer = value(2).flatMap(AnswerRole.init(rawValue:)).map { PromptWording.answer($0, t) } ?? shown
            return t("📱 \(agent): “\(answer)” from the iPhone", "📱 \(agent): „\(answer)“ vom iPhone")
        case .suggestionNotOpen: return t("That suggestion is no longer open.", "Dieser Vorschlag ist nicht mehr offen.")
        case .questionNotOpen: return t("That question is no longer open.", "Diese Frage ist nicht mehr offen.")
        case .questionChanged:
            return t("That question changed meanwhile; have a look at it again.", "Die Frage hat sich inzwischen geändert; schau sie dir noch einmal an.")
        case .questionTooLong:
            return t("This question is too long to show on the iPhone. Answer it on your Mac.",
                     "Diese Frage ist zu lang für das iPhone. Beantworte sie auf deinem Mac.")
        case .signInFirst:
            guard let name = value(0) else { return nil }
            return t("\(name) has to sign in on the Mac first. Open Mochi Squad there, then send your message again.",
                     "\(name) muss sich erst am Mac anmelden. Öffne dort Mochi Squad und schick deine Nachricht danach noch einmal.")
        case .routineNotSavedOtherSquad:
            return t("The routine was not saved: your Mac switched to another squad meanwhile. Save it again if you still want it there.",
                     "Die Routine wurde nicht gespeichert: Dein Mac ist inzwischen in einem anderen Squad. Speichere sie noch einmal, wenn du sie dort willst.")
        case .routineTooLong:
            guard let limit = value(0) else { return nil }
            return t("The routine was not saved: its task is longer than \(limit) characters. Shorten it and save it again.",
                     "Die Routine wurde nicht gespeichert: Ihr Auftrag ist länger als \(limit) Zeichen. Kürze ihn und speichere sie noch einmal.")
        case .routineNotStartable:
            return t("That routine can no longer be started from here.", "Diese Routine lässt sich von hier nicht mehr starten.")
        case .otherSquad:
            guard let squad = value(0) else { return nil }
            return t("Your message was written to another squad than the one your Mac is in now (“\(squad)”), so it was not passed on. Send it again if it is meant for this squad.",
                     "Deine Nachricht war für einen anderen Squad als den, in dem dein Mac jetzt ist („\(squad)“), darum wurde sie nicht weitergegeben. Schick sie noch einmal, wenn sie für diesen Squad ist.")
        case .notSetUp:
            return t("Mochi Squad is not set up yet. Open the app on your Mac first.", "Mochi Squad ist noch nicht eingerichtet. Öffne zuerst die App auf deinem Mac.")
        case .tooOldAfterRestart:
            guard let quoted = value(0) else { return nil }
            return t("A message from your iPhone had not been passed on when your Mac stopped: “\(quoted)”. Send it again if you still need it.",
                     "Eine Nachricht von deinem iPhone war noch nicht weitergegeben, als dein Mac aufhörte: „\(quoted)“. Schick sie noch einmal, wenn du sie noch brauchst.")
        case .notSaved:
            return t("Your Mac could not save your message, so it did nothing with it. It tries again once the Mac can save it.",
                     "Dein Mac konnte deine Nachricht nicht speichern und hat darum nichts damit gemacht. Sie geht noch einmal raus, sobald der Mac sie speichern kann.")
        case .unbound:
            return t("Your message was not passed on: it did not say which squad it is for. Send it again now that the squad is shown.",
                     "Deine Nachricht wurde nicht weitergegeben: Es fehlte, für welchen Squad sie ist. Schick sie noch einmal, jetzt wo der Squad angezeigt wird.")
        case .ideaAccepted:
            guard let text = value(0) else { return nil }
            return t("💡 Suggestion accepted\(fromPhone(value(1), t)): \(text)", "💡 Vorschlag angenommen\(fromPhone(value(1), t)): \(text)")
        case .ideaLater:
            return t("💡 Later\(fromPhone(value(1), t)): the suggestion comes back in three hours.",
                     "💡 Später\(fromPhone(value(1), t)): Der Vorschlag kommt in drei Stunden wieder.")
        case .fileNotSent:
            guard let name = value(0) else { return nil }
            if value(1) == "large" {
                return t("“\(name)” is larger than 25 MB, too large for the iPhone. It stays on your Mac.",
                         "„\(name)“ ist größer als 25 MB und damit zu groß fürs iPhone. Sie bleibt auf deinem Mac.")
            }
            return t("“\(name)” could not be sent: it is no longer there or not in this squad's folder.",
                     "„\(name)“ ließ sich nicht schicken: Sie ist nicht mehr da oder liegt nicht im Ordner dieses Squads.")
        case .filesMissing:
            guard let got = value(0), let all = value(1) else { return nil }
            return t("Only \(got) of \(all) photos or files arrived; your message went on with those. Send the rest again if you need them.",
                     "Nur \(got) von \(all) Fotos oder Dateien sind angekommen; deine Nachricht ging mit diesen weiter. Schick den Rest noch einmal, wenn du ihn brauchst.")
        case .ideaDeclined:
            guard let coordinator = value(0) else { return nil }
            return t("💡 No\(fromPhone(value(1), t)): \(coordinator) suggests nothing like this again.",
                     "💡 Nein\(fromPhone(value(1), t)): \(coordinator) schlägt so etwas nicht mehr vor.")
        }
    }

    private static func fromPhone(_ value: String?, _ t: Translate) -> String {
        value == "phone" ? t(" (from the iPhone)", " (vom iPhone)") : ""
    }

    /// The line that opens the task a suggestion hands over ("Task for Otto:"); an empty name is the coordinator.
    public static func taskFor(_ agent: String, _ t: Translate) -> String {
        agent.isEmpty ? t("Task for the coordinator:", "Auftrag an den Koordinator:") : t("Task for \(agent):", "Auftrag an \(agent):")
    }
}

public extension ChatLine {
    /// The line as this app shows it: an app notice in the language of `t`, everything else as it was written.
    func shown(_ t: NoticeWording.Translate) -> String {
        guard kind == .notice, let word, let text = NoticeWording.text(word, t) else { return self.text }
        return text
    }
}

/// A suggestion's parts as they travel next to its context, so the phone frames them in its own language: the squad,
/// why it helps (the coordinator's words), whom the task is for and the task word for word.
public struct IdeaParts: Codable, Equatable, Sendable {
    public let squad: String?
    public let text: String
    public let agent: String
    public let task: String
    public init(squad: String?, text: String, agent: String, task: String) {
        self.squad = squad; self.text = text; self.agent = agent; self.task = task
    }

    /// The whole suggestion as it is read before "Do it": the same layout on both apps.
    public func context(_ t: NoticeWording.Translate) -> String {
        (squad.map { "Squad: " + $0 + "\n\n" } ?? "") + text + "\n\n" + NoticeWording.taskFor(agent, t) + "\n" + task
    }
}
