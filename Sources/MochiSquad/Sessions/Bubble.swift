import Foundation
import SwiftUI

/// One line of a message as it is drawn: a paragraph, or a list item with its marker set off to the left
/// so that wrapped lines align under the text instead of under the bullet.
struct TextRow: Equatable, Identifiable {
    let id: Int
    /// "•" or "1." for list items, nil for plain paragraphs.
    let marker: String?
    var text: AttributedString
    /// A Markdown table: header row first, then the body. `text` is empty then.
    var table: [[AttributedString]]? = nil
    /// Level of a Markdown heading (1 for "#", 2 for "##" …), nil for everything else.
    var heading: Int? = nil

    /// Splits a block of Markdown into rows. Headings become bold lines, list items keep their marker,
    /// consecutive plain lines stay one paragraph.
    static func rows(_ block: String) -> [TextRow] {
        var result = [TextRow](), plain = [String](), tableLines = [String]()
        func flushTable() {
            guard !tableLines.isEmpty else { return }
            if let cells = table(tableLines) {
                result.append(TextRow(id: result.count, marker: nil, text: AttributedString(), table: cells.map { $0.map(rich) }))
            } else {
                result.append(TextRow(id: result.count, marker: nil, text: rich(tableLines.joined(separator: "\n"))))
            }
            tableLines = []
        }
        func flush() {
            flushTable()
            guard !plain.isEmpty else { return }
            result.append(TextRow(id: result.count, marker: nil, text: rich(plain.joined(separator: "\n"))))
            plain = []
        }
        for raw in block.components(separatedBy: "\n") {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty { flush(); continue }
            // Table lines start with "|"; a table needs its separator line ("|---|---|") as the second line.
            if line.hasPrefix("|") && line.count > 1 {
                if tableLines.isEmpty { flush() }
                tableLines.append(line)
                continue
            }
            flushTable()
            if let item = listItem(line) {
                flush()
                result.append(TextRow(id: result.count, marker: item.marker, text: rich(item.text)))
            } else if line.range(of: #"^#{1,6}\s+\S"#, options: .regularExpression) != nil {
                flush()
                let level = line.prefix { $0 == "#" }.count
                let title = line.drop { $0 == "#" }.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "**", with: "")
                result.append(TextRow(id: result.count, marker: nil, text: rich(title), heading: level))
            } else {
                plain.append(line)
            }
        }
        flush()
        return result
    }

    /// The cells of a Markdown table (header first), or nil when the lines are no table: the second line must be the
    /// separator ("|---|:---:|"). Rows with fewer cells are filled up, extra cells are kept; "\\|" stays a bar.
    static func table(_ lines: [String]) -> [[String]]? {
        func cells(_ line: String) -> [String] {
            var body = line.trimmingCharacters(in: .whitespaces)
            if body.hasPrefix("|") { body.removeFirst() }
            if body.hasSuffix("|") && !body.hasSuffix("\\|") { body.removeLast() }
            let marked = body.replacingOccurrences(of: "\\|", with: "\u{1}")
            return marked.components(separatedBy: "|").map { $0.replacingOccurrences(of: "\u{1}", with: "|").trimmingCharacters(in: .whitespaces) }
        }
        guard lines.count >= 2 else { return nil }
        let separator = cells(lines[1])
        guard !separator.isEmpty, separator.allSatisfy({ $0.range(of: #"^:?-{1,}:?$"#, options: .regularExpression) != nil }) else { return nil }
        // At most `maxRows` body rows and `maxColumns` columns are drawn; a larger table says what was left out.
        let body = lines.dropFirst(2)
        var rows = [cells(lines[0])] + body.prefix(maxRows).map(cells)
        let widest = rows.map(\.count).max() ?? 0
        let width = min(widest, maxColumns)
        rows = rows.map { Array($0.prefix(width)) + Array(repeating: "", count: max(0, width - $0.count)) }
        if body.count > maxRows || widest > maxColumns {
            let note = t("… The table is larger; only part of it is shown.", "… Die Tabelle ist größer; gezeigt wird nur ein Teil.")
            rows.append([note] + Array(repeating: "", count: max(0, width - 1)))
        }
        return rows
    }

    /// The largest Markdown table drawn in a bubble.
    static let maxRows = 60, maxColumns = 12

    /// "- text", "* text", "• text" or "1. text" → marker and text.
    static func listItem(_ line: String) -> (marker: String, text: String)? {
        for bullet in ["- ", "* ", "• "] where line.hasPrefix(bullet) {
            return ("•", String(line.dropFirst(bullet.count)).trimmingCharacters(in: .whitespaces))
        }
        guard let match = line.range(of: #"^\d{1,2}[.)]\s+"#, options: .regularExpression) else { return nil }
        let number = line[match].trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ")", with: ".")
        return (number, String(line[match.upperBound...]))
    }

    /// Inline Markdown. Web addresses (also bare ones such as http://127.0.0.1:4173 or localhost:3000) become links;
    /// file paths, in code spans or plain, become file links (`FileLink`) drawn like words, not like code; other code
    /// spans get a slightly smaller monospaced face on a quiet background.
    static func rich(_ markdown: String) -> AttributedString {
        // Plain text without any mark, address or path needs no parser (most lines of a long chat).
        if !markdown.contains(where: { "*_`[]<>#~\\!&/:".contains($0) }) { return AttributedString(markdown) }
        var text = (try? AttributedString(markdown: markdown, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)))
            ?? AttributedString(markdown)
        // Attribute changes keep the characters, but not necessarily the indices: runs are remembered as offsets.
        let spans = text.runs.map { run in
            (start: text.characters.distance(from: text.startIndex, to: run.range.lowerBound),
             length: text.characters.distance(from: run.range.lowerBound, to: run.range.upperBound),
             code: run.inlinePresentationIntent?.contains(.code) == true, link: run.link)
        }
        for span in spans.reversed() {
            let from = text.characters.index(text.startIndex, offsetBy: span.start)
            let range = from..<text.characters.index(from, offsetBy: span.length)
            if span.code {
                let inner = String(text[range].characters)
                if let link = FileLink.url(for: inner) ?? WebLink.url(for: inner) {
                    text[range].inlinePresentationIntent = nil
                    text[range].link = link
                } else {
                    text[range].font = .system(size: 13, design: .monospaced)
                    text[range].backgroundColor = Color.white.opacity(0.07)
                    text[range].foregroundColor = Color(white: 0.88)
                }
            } else if let link = span.link {
                // [Name](site/index.html): a link to a file of the squad.
                if link.scheme == nil || link.isFileURL {
                    text[range].link = FileLink.url(for: link.isFileURL ? link.path : link.relativeString) ?? link
                }
            } else {
                linkify(&text, in: range)
            }
        }
        return text
    }

    /// Bare web addresses and file paths inside one plain run become links.
    private static func linkify(_ text: inout AttributedString, in range: Range<AttributedString.Index>) {
        let plain = String(text[range].characters)
        guard plain.contains("/") || plain.contains(":") else { return }
        let ns = plain as NSString
        var found = [(NSRange, URL)]()
        for match in WebLink.pattern.matches(in: plain, range: NSRange(location: 0, length: ns.length)) {
            if let url = WebLink.url(for: ns.substring(with: match.range)) { found.append((match.range, url)) }
        }
        for match in FileLink.pattern.matches(in: plain, range: NSRange(location: 0, length: ns.length)) {
            let span = match.range(at: 1)
            guard !found.contains(where: { NSIntersectionRange($0.0, span).length > 0 }),
                  let url = FileLink.url(for: ns.substring(with: span)) else { continue }
            found.append((span, url))
        }
        for (span, url) in found.sorted(by: { $0.0.location > $1.0.location }) {
            guard let lower = Range(span, in: plain) else { continue }
            let start = plain.distance(from: plain.startIndex, to: lower.lowerBound), length = plain.distance(from: lower.lowerBound, to: lower.upperBound)
            let from = text.characters.index(range.lowerBound, offsetBy: start)
            let to = text.characters.index(from, offsetBy: length)
            text[from..<to].link = url
        }
    }
}

/// Web addresses in an answer, with or without "http://": local servers (localhost, 127.0.0.1, 0.0.0.0) and the web.
enum WebLink {
    static let pattern: NSRegularExpression = {
        let local = #"(?:localhost|127\.0\.0\.1|0\.0\.0\.0|\[::1\])(?::\d{2,5})?(?:/[^\s<>"'`)\]]*)?"#
        return (try? NSRegularExpression(pattern: #"(?<![\w@/.-])(?:https?://[^\s<>"'`)\]]+|"# + local + ")",
                                         options: [.caseInsensitive])) ?? NSRegularExpression()
    }()

    /// The address as a link, without trailing punctuation; local servers without a scheme get "http://".
    static func url(for raw: String) -> URL? {
        var value = raw.trimmingCharacters(in: .whitespaces)
        while let last = value.last, ".,;:!?".contains(last) { value.removeLast() }
        guard value.range(of: #"^(?:https?://\S+|(?:localhost|127\.0\.0\.1|0\.0\.0\.0|\[::1\])(?::\d{2,5})?(?:/\S*)?)$"#,
                          options: [.regularExpression, .caseInsensitive]) != nil else { return nil }
        if !value.lowercased().hasPrefix("http") { value = "http://" + value }
        guard let url = URL(string: value), url.host?.isEmpty == false else { return nil }
        return url
    }
}

/// A file named in an answer, as a link the chat opens itself (RowsView): "mochi-file:" plus the path as written.
/// Which file it is, and whether it may be opened, is decided only on the click (FileMentions.resolve).
enum FileLink {
    static let scheme = "mochi-file"
    /// Absolute and home paths in plain text, and relative paths with a folder, ending in a file extension.
    static let pattern: NSRegularExpression = {
        (try? NSRegularExpression(pattern: #"(?<![\w/.~@:-])((?:~/|/|\.{1,2}/)?[\p{L}\p{N}_.+-]+(?:/[\p{L}\p{N}_.+-]+)*/[\p{L}\p{N}_.+-]+\.[A-Za-z][A-Za-z0-9]{0,7}|(?:~/|/)[\p{L}\p{N}_.+-]+\.[A-Za-z][A-Za-z0-9]{0,7})(?::\d+(?::\d+)?)?(?![\w/-])"#))
            ?? NSRegularExpression()
    }()

    static func url(for raw: String) -> URL? {
        let value = raw.trimmingCharacters(in: .whitespaces)
        let ext = (FileMentions.stripLocation(value) as NSString).pathExtension.lowercased()
        guard FileMentions.looksLikePath(value), value.contains("/") || FileMentions.knownTypes.contains(ext) else { return nil }
        var parts = URLComponents()
        parts.scheme = scheme
        parts.path = value
        return parts.url
    }

    /// The path a file link carries.
    static func path(of url: URL) -> String? {
        guard url.scheme == scheme else { return nil }
        return URLComponents(url: url, resolvingAgainstBaseURL: false)?.path
    }
}

/// A speech bubble, prepared once: Markdown parsed, day lines set.
/// Agent answers are split by paragraph, like messages typed one after the other.
struct Bubble: Identifiable, Equatable {
    /// `note`: a small line of the app in the chat (a summed-up chat goes on fresh), drawn centred, no bubble.
    enum Kind: Equatable { case user, agent, code, note }
    let id: String
    let kind: Kind
    /// What is drawn: paragraphs and list items. Code bubbles and the user's own messages have one row.
    let rows: [TextRow]
    let plain: String
    /// Sender of a message from agent to agent or from the team chat.
    let relayedFrom: String?
    let relayedVia: String?
    /// Agent post between Mochi and its helpers: a task Mochi handed out, or what a helper reported back. Such a
    /// message is the agents' own business; the chat shows it as one quiet line that opens on a click.
    enum Post: Equatable { case task, report }
    var post: Post?
    /// Files attached to an own message, relative to the project.
    var attachments = [String]()
    /// Paths an agent answer names (FileMentions.candidates), on the last bubble of the answer; the chat shows
    /// previews of those that exist.
    var mentions = [String]()
    /// Own messages: when the agent's client took the message into its history, shown as "Read at 18:36".
    var read: Date?
    /// The message was only queued by the client while it worked: `read` is then the time it was queued.
    var queued = false
    /// The whole message this bubble is part of (an answer is split into several bubbles): "Copy message" and
    /// "Forward to" take all of it, not just the paragraph clicked.
    var message = ""
    /// The client's own note (ChatLine.synthetic), not the model's answer.
    var synthetic = false
    /// The client's note that its sign-in ran out: drawn as one plain sentence with a button to sign in again; the
    /// note itself (`message`) only under "Details".
    var signIn: Provider?
    /// The user's message came from a messenger ("Telegram", "WhatsApp", "iPhone"): shown with its sign.
    var source: String?
    /// Mochi's answer to a messenger message went there as well: a small note under its last bubble.
    var sentTo: String?
    /// First bubble of a new day: "Today 9:40".
    let day: String?
    /// Gap above in points.
    let gap: Double

    /// `after` is the last line already shown when bubbles are appended to an existing history.
    static func make(from lines: [ChatLine], after: ChatLine? = nil) -> [Bubble] {
        let calendar = Calendar.current
        func dayLabel(_ date: Date) -> String {
            calendar.isDateInToday(date) ? t("Today", "Heute") : calendar.isDateInYesterday(date) ? t("Yesterday", "Gestern")
                : date.formatted(.dateTime.weekday(.wide).day().month(.wide).year().locale(L10n.language.locale))
        }
        var result = [Bubble]()
        var previousDay = after.flatMap { Timestamp.date($0.timestamp) }.map(dayLabel)
        var previousRole = after?.role
        // After a routine run's task: its answer stays out when it only says "nothing new".
        var inRoutine = after.map { $0.role == "user" && $0.text.hasPrefix(RelayedMessage.routineMark) } ?? false
        for line in lines {
            if line.role == "user" { inRoutine = line.text.hasPrefix(RelayedMessage.routineMark) }
            else if inRoutine, RelayedMessage.nothingNew(line.text) { continue }
            let date = Timestamp.date(line.timestamp)
            var day: String?
            if let date {
                let label = dayLabel(date)
                if label != previousDay { day = label + " " + date.formatted(.dateTime.hour().minute().locale(L10n.language.locale)); previousDay = label }
            }
            let follows = previousRole == line.role && day == nil
            let first = result.isEmpty && after == nil
            previousRole = line.role
            if line.role == "user", let note = RelayedMessage.routineNote(line.text, at: date) {
                // The task of a routine or watcher run: the app wrote it, not the user. One small line instead.
                result.append(Bubble(id: "\(line.id).0", kind: .note, rows: [], plain: note, relayedFrom: nil, relayedVia: nil,
                                     message: note, day: day, gap: first ? 0 : 14))
                continue
            }
            if line.role == "user", let note = RelayedMessage.handoverNote(line.text) {
                // The task the app starts a fresh session with after a hand-over: not the user's words, so one line
                // in the user's language instead of a bubble with the summary and the app's instructions.
                result.append(Bubble(id: "\(line.id).0", kind: .note, rows: [], plain: note, relayedFrom: nil, relayedVia: nil,
                                     message: note, day: day, gap: first ? 0 : 14))
                continue
            }
            if line.role == "user", let remote = RelayedMessage.parseMessenger(line.text) {
                // The user's own words from a messenger: their bubble with the messenger's sign, without the app's
                // header and its note to Mochi. Files sent from the phone are attachments as on the Mac.
                let parts = Attachments.split(remote.body)
                result.append(Bubble(id: "\(line.id).0", kind: .user, rows: [TextRow(id: 0, marker: nil, text: AttributedString(parts.text))],
                                     plain: parts.text, relayedFrom: nil, relayedVia: nil, attachments: parts.files, read: date,
                                     queued: line.queued == true, message: parts.text, source: remote.channel, day: day,
                                     gap: first ? 0 : (follows ? 4 : 14)))
                continue
            }
            if line.role == "user" {
                let relay = RelayedMessage.parse(line.text)
                // Attachments exist only on own messages; relayed text from agents is not read as a file list.
                let parts = relay == nil ? Attachments.split(line.text) : (text: relay!.body, files: [])
                let shown = parts.text
                // Agent post is written by a model, in Markdown: drawn as such once it is opened.
                let post = RelayedMessage.post(line.text)
                result.append(Bubble(id: "\(line.id).0", kind: .user,
                                     rows: post == nil ? [TextRow(id: 0, marker: nil, text: AttributedString(shown))] : TextRow.rows(shown), plain: shown,
                                     relayedFrom: relay?.sender, relayedVia: relay?.via, post: post, attachments: parts.files, read: date,
                                     queued: line.queued == true, message: shown, day: day,
                                     gap: first ? 0 : (follows ? 4 : 14)))
                continue
            }
            // The client's own note that its sign-in ran out (a routine run may hand it over as its answer, too).
            if line.synthetic == true || (inRoutine && line.text.count <= 600),
               let provider = SignInTrouble.provider(in: line.text, strict: line.synthetic != true) {
                let plain = SignInTrouble.message(provider, routines: inRoutine)
                result.append(Bubble(id: "\(line.id).0", kind: .agent, rows: [TextRow(id: 0, marker: nil, text: AttributedString(plain))],
                                     plain: plain, relayedFrom: nil, relayedVia: nil, message: line.text, synthetic: true, signIn: provider,
                                     day: day, gap: first ? 0 : (follows ? 4 : 18)))
                continue
            }
            // A skill written after "Show me" stands as a card under the answer, not as a block of text.
            let answer = DemoBrief.withoutSkill(line.text)
            let parts = paragraphs(answer)
            let mentions = FileMentions.candidates(in: answer)
            for (k, part) in parts.enumerated() {
                let rows = part.code ? [TextRow(id: 0, marker: nil, text: AttributedString(part.text))] : TextRow.rows(part.text)
                result.append(Bubble(id: "\(line.id).\(k)", kind: part.code ? .code : .agent, rows: rows, plain: part.text,
                                     relayedFrom: nil, relayedVia: nil, mentions: k == parts.count - 1 ? mentions : [], message: line.text, synthetic: line.synthetic == true,
                                     sentTo: k == parts.count - 1 ? line.via : nil, day: k == 0 ? day : nil,
                                     gap: first && k == 0 ? 0 : (k > 0 ? (part.text.hasPrefix("#") ? 16 : 6) : follows ? 4 : 18)))
            }
        }
        return result
    }

    /// Splits an answer into paragraphs and code blocks. A list stays together with its lead-in line.
    static func paragraphs(_ text: String) -> [(text: String, code: Bool)] {
        var result = [(String, Bool)](), block = [String](), fenced = false
        func flush(_ code: Bool) {
            let joined = block.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
            if !joined.isEmpty { result.append((joined, code)) }
            block = []
        }
        for raw in text.components(separatedBy: "\n") {
            let bare = raw.trimmingCharacters(in: .whitespaces)
            if !fenced, bare.hasPrefix("```"), bare.hasSuffix("```"), bare.count > 6 {
                flush(false); block = [String(bare.dropFirst(3).dropLast(3))]; flush(true); continue
            }
            if bare.hasPrefix("```") { flush(fenced); fenced.toggle(); continue }
            if fenced { block.append(raw); continue }
            if bare.isEmpty { flush(false); continue }
            block.append(raw)
        }
        flush(fenced)
        // Short lead-in lines ("…:") and headings stay with what follows; so do the items of one list.
        var merged = [(text: String, code: Bool)]()
        for piece in result {
            if let last = merged.last, !last.code, !piece.1 {
                let lead = last.text.count < 80 && (last.text.hasSuffix(":") || last.text.hasPrefix("#") || last.text.hasPrefix("**"))
                let tail = last.text.components(separatedBy: "\n").last ?? ""
                let list = TextRow.listItem(tail.trimmingCharacters(in: .whitespaces)) != nil
                    && TextRow.listItem(piece.0.trimmingCharacters(in: .whitespaces)) != nil
                if lead || list { merged[merged.count - 1].text += "\n" + piece.0; continue }
            }
            merged.append(piece)
        }
        return merged
    }
}

/// Timestamps from the histories (ISO 8601, with or without fractional seconds).
enum Timestamp {
    private static let fine: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()
    private static let plain = ISO8601DateFormatter()
    static func date(_ stamp: String) -> Date? {
        guard stamp.count > 8 else { return nil }
        // The clients write "2026-11-30T08:00:00.123Z"; read by hand, that is about a hundred times faster than the
        // formatters (a long chat has thousands). Anything else goes to the formatters.
        return fast(stamp) ?? fine.date(from: stamp) ?? plain.date(from: stamp)
    }

    /// "YYYY-MM-DDTHH:MM:SS", optional fraction, then "Z" or "±HH:MM". nil for anything else.
    static func fast(_ stamp: String) -> Date? {
        let bytes = Array(stamp.utf8)
        guard bytes.count >= 20, bytes[4] == 45, bytes[7] == 45, bytes[10] == 84 || bytes[10] == 32, bytes[13] == 58, bytes[16] == 58 else { return nil }
        func number(_ from: Int, _ count: Int) -> Int? {
            var value = 0
            for index in from..<(from + count) {
                let byte = bytes[index]
                guard (48...57).contains(byte) else { return nil }
                value = value * 10 + Int(byte - 48)
            }
            return value
        }
        guard let year = number(0, 4), let month = number(5, 2), let day = number(8, 2), let hour = number(11, 2),
              let minute = number(14, 2), let second = number(17, 2), (1...12).contains(month), (1...31).contains(day),
              hour < 24, minute < 60, second < 61 else { return nil }
        var at = 19, fraction = 0.0
        if at < bytes.count, bytes[at] == 46 {
            at += 1
            var scale = 0.1
            while at < bytes.count, (48...57).contains(bytes[at]) { fraction += Double(bytes[at] - 48) * scale; scale /= 10; at += 1 }
        }
        guard at < bytes.count else { return nil }
        var offset = 0
        if bytes[at] == 90 {
            guard at + 1 == bytes.count else { return nil }
        } else if bytes[at] == 43 || bytes[at] == 45, bytes.count == at + 6, bytes[at + 3] == 58,
                  let hours = number(at + 1, 2), let minutes = number(at + 4, 2) {
            offset = (hours * 3600 + minutes * 60) * (bytes[at] == 45 ? -1 : 1)
        } else { return nil }
        // Days since 1970-01-01 for the proleptic Gregorian calendar (H. Hinnant's days_from_civil).
        let y = month <= 2 ? year - 1 : year
        let era = (y >= 0 ? y : y - 399) / 400
        let yoe = y - era * 400
        let doy = (153 * (month + (month > 2 ? -3 : 9)) + 2) / 5 + day - 1
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        let days = era * 146_097 + doe - 719_468
        let seconds = Double(days * 86_400 + hour * 3600 + minute * 60 + second - offset) + fraction
        return Date(timeIntervalSince1970: seconds)
    }
    static func string(_ date: Date) -> String { plain.string(from: date) }
}

/// Messages that Mochi Squad routes into an agent's chat: agent post and team chat.
/// The wording is English because agents read it; the German forms of earlier versions are still recognised.
enum RelayedMessage {
    static let postPrefix = "Message from "
    static let teamPrefix = "Team chat · "
    /// A message of the user from a messenger (the iPhone, Telegram, WhatsApp): a conversation with the coordinator,
    /// not the team chat. "Messenger · iPhone · Alex: …"
    static let messengerPrefix = "Messenger · "
    /// A cue of the app itself to an agent (the welcome after the tour, say). The user did not write it, so the
    /// agent's chat leaves it out and shows only the answer.
    static let appPrefix = "Mochi Squad · "

    /// How a cue of the app is named where it would otherwise show (chat list, accessibility, the computer panel):
    /// a short line in the user's language instead of the internal English task. nil for anything else.
    static func cueLabel(_ text: String, agent: String) -> String? {
        guard text.hasPrefix(appPrefix) else { return nil }
        if text.contains("finished the tour") { return t("\(agent) greets you", "\(agent) begrüßt dich") }
        if text.contains(" just taught you the skill ") { return t("\(agent) learns a new skill", "\(agent) lernt einen neuen Skill") }
        if text.contains(" would like to get to know ") { return t("\(agent) gets to know you", "\(agent) lernt dich kennen") }
        if text.contains(" passes on what ") { return t("\(agent) takes over a colleague's knowledge", "\(agent) übernimmt das Wissen eines Kollegen") }
        if text.contains(" just showed you a task once") { return t("\(agent) learns what you showed", "\(agent) lernt, was du gezeigt hast") }
        if text.contains("Do it once, I'll watch") { return t("\(agent) tries what you showed", "\(agent) probiert aus, was du gezeigt hast") }
        return t("A note from Mochi Squad for \(agent)", "Hinweis von Mochi Squad an \(agent)")
    }
    /// What the chat shows instead of the task a fresh session starts with after a hand-over (SessionManager.compactTask,
    /// standInTask, returnTask): one short line in the user's language. Only the app starts a message with the
    /// summary mark (`neutral` sets typed text apart). nil for anything else.
    static func handoverNote(_ text: String) -> String? {
        guard text.hasPrefix(SessionManager.compactMark) else { return nil }
        // The app's closing paragraph says why; the summary before it is the model's and is not looked at.
        let closing = text.components(separatedBy: "\n\n").last ?? ""
        if closing.contains(" reached its usage limit, so this conversation continues on ") {
            return t("Your plan reached its limit, so the chat goes on with another plan, from a short summary.",
                     "Dein Abo hat sein Limit erreicht, darum geht der Chat mit einem anderen Abo weiter, anhand einer kurzen Zusammenfassung.")
        }
        if closing.contains(" is free again, so this conversation is back on it ") {
            return t("Your own plan is free again, so the chat goes on with it, from a short summary.",
                     "Dein eigenes Abo ist wieder frei, darum geht der Chat damit weiter, anhand einer kurzen Zusammenfassung.")
        }
        return t("The chat was summed up and goes on fresh. The earlier chat is under “More chats”.",
                 "Der Chat wurde zusammengefasst und geht frisch weiter. Der frühere Chat liegt unter „Weitere Chats“.")
    }
    /// Start of the task of a routine or watcher run as the history reader hands it over (history.routine_text): the
    /// mark, the routine's id when the briefing named it, then the task on the next line. Only the reader writes it.
    static let routineMark = "[Mochi Squad · Routine]"
    /// What the chat shows instead of a routine run's task: one short line in the user's language with the time of the
    /// run. nil for anything else.
    static func routineNote(_ text: String, at date: Date?) -> String? {
        guard text.hasPrefix(routineMark) else { return nil }
        let head = text.prefix { $0 != "\n" }
        let id = head.dropFirst(routineMark.count).trimmingCharacters(in: .whitespaces)
        let task = text.contains("\n") ? String(text[text.index(after: text.firstIndex(of: "\n")!)...]) : ""
        let name = Routine.title(id: id, task: task)
        // A check that may answer "nothing new" looks; anything else simply ran.
        let checks = task.contains("NOTHING_NEW")
        guard let date else {
            if let name { return checks ? t("Routine “\(name)” checked", "Routine „\(name)“ hat nachgesehen") : t("Routine “\(name)” ran", "Routine „\(name)“ ist gelaufen") }
            return checks ? t("A routine checked", "Eine Routine hat nachgesehen") : t("A routine ran", "Eine Routine ist gelaufen")
        }
        let time = date.formatted(.dateTime.hour().minute().locale(L10n.language.locale))
        if let name {
            return checks ? t("Routine “\(name)” checked at \(time)", "Routine „\(name)“ hat um \(time) nachgesehen")
                : t("Routine “\(name)” ran at \(time)", "Routine „\(name)“ ist um \(time) gelaufen")
        }
        return checks ? t("A routine checked at \(time)", "Eine Routine hat um \(time) nachgesehen")
            : t("A routine ran at \(time)", "Eine Routine ist um \(time) gelaufen")
    }
    /// A routine's answer that only says "nothing new" (routine.py's silent): the chat leaves it out.
    static func nothingNew(_ text: String) -> Bool {
        let last = text.split(whereSeparator: \.isNewline).last { !$0.trimmingCharacters(in: .whitespaces).isEmpty } ?? ""
        return last.trimmingCharacters(in: CharacterSet(charactersIn: " \t`*_\"'.")) == "NOTHING_NEW"
    }
    static let teamContext = "\n\n[Recent team chat]"
    static let teamHint = "\n[Note] "
    /// Ends a helper's report in the message its coordinator gets; what follows is the app's own word to the
    /// coordinator and is not shown. A marker of its own, so a line starting "[Note]" in a task or report is just text.
    static let reportNote = "\n\n[Mochi Squad · end of the helper's report] "
    private static let legacyPostPrefix = "Nachricht von "
    private static let legacyTeamPrefix = "Team-Chat · "
    private static let legacyCuts = ["\n\n[Verlauf im Team-Chat]", "\n[Hinweis] "]

    /// Put in front of text the user typed when it starts like one of the app's own headers: an invisible word joiner,
    /// so that typed or quoted text can never pass for a squad chat, messenger, post or app message. Only the app
    /// writes those headers, which is what routing and the chat filter rely on.
    static let neutralMark = "\u{2060}"

    /// A name as it stands in a header: no colons or line breaks, at most 40 characters (the parsers' limit).
    static func headerName(_ name: String) -> String {
        let flat = name.components(separatedBy: CharacterSet(charactersIn: ":").union(.newlines)).joined(separator: " ")
            .trimmingCharacters(in: .whitespaces)
        return String((flat.isEmpty ? "User" : flat).prefix(40))
    }

    /// A job title as it stands in a post header: without what ends the name part ("(", ")", ":") or a line, and short.
    static func headerJob(_ job: String) -> String {
        let flat = job.components(separatedBy: CharacterSet(charactersIn: ":()").union(.newlines)).joined(separator: " ")
            .trimmingCharacters(in: .whitespaces)
        return String(flat.prefix(40))
    }

    /// Wrappers the history reader takes off a user message before the chat and the router see it (history.user_text):
    /// pasted-content tags, the session line and the briefing. Text starting with one of them is neutralised as well,
    /// otherwise taking the wrapper off would uncover a header inside it.
    static let briefingMark = "[Mochi Squad · Briefing]"
    static let readerWrappers = ["<pasted_content", "</pasted_content", briefingMark]

    static func neutral(_ text: String) -> String {
        let start = text.drop { $0.isWhitespace }
        let headers = [teamPrefix, legacyTeamPrefix, messengerPrefix, appPrefix, postPrefix, legacyPostPrefix, SessionManager.compactMark,
                       routineMark]
            + readerWrappers
        // A session line counts only with a briefing after it, as in the reader.
        let session = (start.hasPrefix("Session ") || start.hasPrefix("Sitzung ")) && text.contains(briefingMark)
        return session || headers.contains(where: { start.hasPrefix($0) }) ? neutralMark + text : text
    }

    static func parse(_ text: String) -> (sender: String, body: String, via: String)? {
        if let remote = parseMessenger(text) {
            return (remote.sender, remote.body, from(remote.channel))
        }
        if let team = parseTeam(text) { return (team.sender, team.body, t("in the squad chat", "im Squad-Chat")) }
        guard let prefix = [postPrefix, legacyPostPrefix].first(where: text.hasPrefix), let colon = text.firstIndex(of: ":") else { return nil }
        let head = text[text.index(text.startIndex, offsetBy: prefix.count)..<colon]
        let name = head.split(separator: "(").first.map { $0.trimmingCharacters(in: .whitespaces) } ?? ""
        // The same limit as headerName, which writes these headers.
        guard !name.isEmpty, name.count <= 40 else { return nil }
        // A note of the app after the text (a helper's report carries one for the coordinator) is not part of the message.
        var body = String(text[text.index(after: colon)...])
        // The app's closing word after a report is the last thing in the message: cut there, at its last occurrence.
        if let range = body.range(of: reportNote, options: .backwards) { body = String(body[..<range.lowerBound]) }
        return (name, body.trimmingCharacters(in: .whitespacesAndNewlines), t("via agent post", "über Agenten-Post"))
    }

    /// A helper's report as the app hands it to the coordinator: agent post that ends with the app's closing word.
    /// Text the user typed never starts with a post header (see `neutral`), and agents cannot post to a coordinator.
    static func isReport(_ text: String) -> Bool { post(text) == .report && text.contains(reportNote) }

    /// Agent post, as opposed to the team chat and the messengers: a task from the coordinator (its header says
    /// "(coordinator)") or anything else one agent sent another, such as a helper's report. nil for other text.
    static func post(_ text: String) -> Bubble.Post? {
        guard parseMessenger(text) == nil, parseTeam(text) == nil, parse(text) != nil, let colon = text.firstIndex(of: ":") else { return nil }
        return text[..<colon].hasSuffix("(coordinator)") ? .task : .report
    }

    /// A message the coordinator answers for the team chat and the messengers: from the team chat or from a messenger.
    static func isTeam(_ text: String) -> Bool { parseTeam(text) != nil || parseMessenger(text) != nil }

    /// A squad chat message: its round is shown in the squad chat only. A messenger message is not one of them: the
    /// user wrote it to Mochi, so it and Mochi's answer stand in Mochi's own chat as well.
    static func isSquadChat(_ text: String) -> Bool { parseTeam(text) != nil }

    /// Where a message of the user came from, in a few words: "via Telegram", "from the iPhone".
    static func from(_ channel: String) -> String {
        channel == "iPhone" ? t("from the iPhone", "vom iPhone") : t("via \(channel)", "über \(channel)")
    }

    /// Under Mochi's answer to a messenger message: where else it went.
    static func sentTo(_ channel: String) -> String {
        channel == "iPhone" ? t("Also sent to your iPhone", "Auch an dein iPhone geschickt")
            : t("Also sent to \(channel)", "Auch an \(channel) geschickt")
    }

    static func messenger(_ channel: String, sender: String) -> String {
        messengerPrefix + channel.replacingOccurrences(of: ":", with: "") + " · " + sender + ": "
    }

    static func parseMessenger(_ text: String) -> (channel: String, sender: String, body: String)? {
        guard text.hasPrefix(messengerPrefix) else { return nil }
        let rest = text.dropFirst(messengerPrefix.count)
        guard let dot = rest.range(of: " · "), let colon = rest[dot.upperBound...].firstIndex(of: ":") else { return nil }
        let channel = String(rest[..<dot.lowerBound]), sender = rest[dot.upperBound..<colon].trimmingCharacters(in: .whitespaces)
        guard !channel.isEmpty, channel.count < 30, !sender.isEmpty, sender.count <= 40 else { return nil }
        var body = String(rest[rest.index(after: colon)...])
        for cut in [teamContext, teamHint] + legacyCuts {
            if let range = body.range(of: cut) { body = String(body[..<range.lowerBound]) }
        }
        return (channel, sender, body.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    static func parseTeam(_ text: String) -> (sender: String, body: String)? {
        guard let prefix = [teamPrefix, legacyTeamPrefix].first(where: text.hasPrefix), let colon = text.firstIndex(of: ":") else { return nil }
        let sender = text[text.index(text.startIndex, offsetBy: prefix.count)..<colon].trimmingCharacters(in: .whitespaces)
        var body = String(text[text.index(after: colon)...])
        for cut in [teamContext, teamHint] + legacyCuts {
            if let range = body.range(of: cut) { body = String(body[..<range.lowerBound]) }
        }
        return sender.isEmpty || sender.count > 40 ? nil : (sender, body.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}

/// A real mention: "@name" with word boundaries, so "press@otto.de" calls nobody.
enum Mention {
    /// Words that address the whole team, in both interface languages.
    static let everyone = ["all", "everyone", "team", "alle"]

    private static var cache = [String: NSRegularExpression]()
    private static let lock = NSLock()

    static func contains(_ text: String, _ name: String) -> Bool {
        lock.lock()
        let regex: NSRegularExpression
        if let known = cache[name.lowercased()] { regex = known } else {
            let pattern = "(?<![\\p{L}\\p{N}._-])@" + NSRegularExpression.escapedPattern(for: name) + "(?![\\p{L}\\p{N}])"
            regex = (try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive])) ?? NSRegularExpression()
            cache[name.lowercased()] = regex
        }
        lock.unlock()
        return regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
    }

    static func addressesEveryone(_ text: String) -> Bool { everyone.contains { contains(text, $0) } }
}
