import Foundation

/// While a whiteboard is open beside a chat, every message the user sends carries one line naming the board, so the
/// agent knows to draw along (the guide explains the format). The line is the app's own: it is never shown in the
/// chat, only sent.
enum BoardCue {
    static let opening = "\n\n[Whiteboard open: "

    /// The app's guide for agents (copied there by the launcher), where the board's format is explained.
    static var guide: URL { AppPaths.shared.appendingPathComponent("guide/MOCHI-SQUAD.md") }

    static func line(for board: URL, project: URL) -> String {
        let base = project.standardizedFileURL.path + "/"
        let path = board.standardizedFileURL.path
        let shown = path.hasPrefix(base) ? String(path.dropFirst(base.count)) : path
        return opening + shown + " · draw along there; format: section \"Whiteboard\" in " + guide.path + "]"
    }

    /// The message without the app's board line.
    static func strip(_ text: String) -> String {
        guard let start = text.range(of: opening, options: .backwards),
              let end = text.range(of: "]", range: start.upperBound..<text.endIndex) else { return text }
        var result = text
        result.removeSubrange(start.lowerBound..<end.upperBound)
        return result
    }

    /// The board a message names, as written.
    static func board(in text: String) -> String? {
        guard let start = text.range(of: opening, options: .backwards),
              let end = text.range(of: " · ", range: start.upperBound..<text.endIndex) else { return nil }
        return String(text[start.upperBound..<end.lowerBound])
    }

    /// "Let's do whiteboard mode", "mach mir ein Whiteboard zu …", "open a whiteboard": the user asks for the board.
    static func wantsBoard(_ text: String) -> Bool {
        let lower = text.lowercased()
        guard lower.contains("whiteboard") || lower.contains("white board") || lower.contains("tafel") else { return false }
        let patterns = [
            "whiteboard[- ]?(modus|mode)", "(lass|lasst) uns .*(whiteboard|tafel)", "(mach|erstell|öffne|zeig|starte?)\\w* (mir |uns )?(ein(e|en)? |das |die )?(whiteboard|white board|tafel)",
            "(let'?s|let us) .*whiteboard", "(open|start|make|create|show)( me| us)? (a |an |the )?(new )?(whiteboard|white board)",
            "auf (dem|einem|das|ein) whiteboard", "on (a|the) whiteboard",
        ]
        return patterns.contains { lower.range(of: $0, options: .regularExpression) != nil }
    }
}
