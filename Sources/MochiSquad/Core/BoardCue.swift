import Foundation

/// While a whiteboard is open beside a chat, every message the user sends carries one line naming the board, so the
/// agent knows to draw along (the guide explains the format). The line is the app's own: it is never shown in the
/// chat, only sent.
enum BoardCue {
    static let opening = "\n\n[Whiteboard open: "

    /// The app's guide for agents (copied there by the launcher), where the board's format is explained.
    static var guide: URL { AppPaths.shared.appendingPathComponent("guide/MOCHI-SQUAD.md") }

    static let closing = " · draw along there; format: section \"Whiteboard\" in "

    static func line(for board: URL, project: URL) -> String {
        let base = project.standardizedFileURL.path + "/"
        let path = board.standardizedFileURL.path
        let shown = path.hasPrefix(base) ? String(path.dropFirst(base.count)) : path
        return opening + shown + closing + guide.path + "]"
    }

    /// Where the app's own line sits: whole, on one line, at the very end of the message or right before the list of
    /// attachments the app adds after it. A line the user quotes elsewhere in the text is theirs and stays.
    private static func cue(in text: String) -> (range: Range<String.Index>, board: String)? {
        guard let start = text.range(of: opening, options: .backwards),
              let close = text.range(of: closing, range: start.upperBound..<text.endIndex),
              let end = text.range(of: "]", range: close.upperBound..<text.endIndex) else { return nil }
        let board = text[start.upperBound..<close.lowerBound], rest = text[end.upperBound...]
        guard !board.isEmpty, !board.contains("\n"), !text[close.upperBound..<end.lowerBound].contains("\n"),
              rest.isEmpty || [Attachments.marker, Attachments.legacyMarker].contains(where: { rest.hasPrefix($0) }) else { return nil }
        return (start.lowerBound..<end.upperBound, String(board))
    }

    /// The message without the app's board line.
    static func strip(_ text: String) -> String {
        guard let cue = cue(in: text) else { return text }
        var result = text
        result.removeSubrange(cue.range)
        return result
    }

    /// The board a message names, as written.
    static func board(in text: String) -> String? { cue(in: text)?.board }

    /// "Let's do whiteboard mode", "mach mir ein Whiteboard zu …", "open a whiteboard": the user asks for the board.
    /// Not when the same sentence says no ("bitte keinen Whiteboard-Modus", "don't open a whiteboard").
    static func wantsBoard(_ text: String) -> Bool {
        let lower = text.lowercased().replacingOccurrences(of: "’", with: "'")
        guard lower.contains("whiteboard") || lower.contains("white board") || lower.contains("tafel") else { return false }
        let patterns = [
            "whiteboard[- ]?(modus|mode)", "(lass|lasst) uns .*(whiteboard|tafel)", "(mach|erstell|öffne|zeig|starte?)\\w* (mir |uns )?(ein(e|en)? |das |die )?(whiteboard|white board|tafel)",
            "(let'?s|let us) .*whiteboard", "(open|start|make|create|show)( me| us)? (a |an |the )?(new )?(whiteboard|white board)",
            "auf (dem|einem|das|ein) whiteboard", "on (a|the) whiteboard",
            "(ein(e|en)?|das|die|den) (neue[sn]? )?(whiteboard|white board|tafel) (auf)?(machen|öffnen|starten|zeigen|erstellen)",
        ]
        let no = "\\b(kein\\w*|nicht|nie|niemals|ohne|no|not|never|without|dont|cannot)\\b|n't\\b"
        let firm = "\\b(kein\\w*|nie|niemals|ohne|no|never|without|dont)\\b|don't\\b"
        // Sentence by sentence, so a "no" elsewhere in the message does not count. A plain "nicht"/"not" in a question
        // is a polite ask ("Kannst du nicht ein Whiteboard öffnen?"), not a no.
        guard let split = try? NSRegularExpression(pattern: "[^.!?;\\n]+[.!?;\\n]?") else { return false }
        return split.matches(in: lower, range: NSRange(lower.startIndex..., in: lower)).contains { match in
            guard let range = Range(match.range, in: lower) else { return false }
            let sentence = String(lower[range])
            guard patterns.contains(where: { sentence.range(of: $0, options: .regularExpression) != nil }) else { return false }
            let question = sentence.hasSuffix("?")
            return sentence.range(of: question ? firm : no, options: .regularExpression) == nil
        }
    }
}
