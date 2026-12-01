import AppKit
import SwiftUI

/// Feedback goes to the repository as an issue. The link only picks the template; filling in and sending happens in the browser.
enum Feedback {
    static let repository = "https://github.com/fabianheimann5128/mochi-squad"

    enum Kind { case bug, idea }

    static func url(_ kind: Kind) -> URL {
        var parts = URLComponents(string: repository + "/issues/new")!
        parts.queryItems = [URLQueryItem(name: "template", value: kind == .bug ? "bug.md" : "feature.md")]
        return parts.url!
    }

    static var appVersion: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev" }

    /// Text of the changelog from the app bundle: CHANGELOG.md, or CHANGELOG.de.md for the German interface.
    static var changelog: String {
        let names = L10n.language == .de ? ["CHANGELOG.de", "CHANGELOG"] : ["CHANGELOG"]
        return names.lazy.compactMap { Bundle.main.url(forResource: $0, withExtension: "md") }
            .compactMap { try? String(contentsOf: $0, encoding: .utf8) }.first ?? ""
    }
}

/// One entry of the changelog: an optional bold lead ("**Telegram.** Reach your team …") and the text after it.
struct ChangeItem: Equatable {
    let title: String?
    let text: String

    init(_ line: String) {
        if line.hasPrefix("**"), let end = line.dropFirst(2).range(of: "**") {
            title = String(line.dropFirst(2)[..<end.lowerBound]).trimmingCharacters(in: CharacterSet(charactersIn: ".: "))
            text = String(line[end.upperBound...]).trimmingCharacters(in: .whitespaces)
        } else {
            title = nil
            text = line
        }
    }

    /// A fitting symbol, chosen by what the entry talks about.
    var symbol: String {
        let words = ((title ?? "") + " " + text).lowercased()
        let table: [(String, [String])] = [
            ("paperplane.fill", ["telegram"]), ("phone.bubble.fill", ["whatsapp"]), ("globe", ["english", "englisch", "language", "sprache"]),
            ("sidebar.left", ["icon bar", "symbolleiste"]), ("text.bubble.fill", ["chats read", "chats lesen", "formatting"]),
            ("person.2.fill", ["coordinator", "koordinator"]), ("clock.fill", ["routine"]), ("checkmark.shield.fill", ["review", "prüfung", "fixes", "korrekturen"]),
            ("paperclip", ["attach", "anhängen"]), ("mic.fill", ["dictate", "einsprechen"]), ("desktopcomputer", ["computer"]),
            ("lock.fill", ["access", "zugriff"]), ("face.smiling", ["mochi"]),
        ]
        return table.first { $0.1.contains(where: words.contains) }?.0 ?? "sparkles"
    }
}

/// "What's new?": the latest version as a short illustrated list, earlier versions folded away below it.
struct WhatsNew: View {
    @Environment(\.dismiss) private var dismiss
    @State private var showEarlier = false
    /// The entries opened to read in full (by their place in the list).
    @State private var opened = Set<Int>()
    @State private var contentHeight: CGFloat = 480
    /// Tallest list that still leaves room for header and footer on a small display.
    private static var tallest: CGFloat { max(320, (NSScreen.main?.visibleFrame.height ?? 800) - 320) }

    private struct ContentHeight: PreferenceKey {
        static let defaultValue: CGFloat = 0
        static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
    }

    /// (heading, items) per version, newest first. An indented item ("  - …") belongs to the one above it.
    static func sections(_ text: String) -> [(title: String, items: [String])] {
        entries(text).map { ($0.title, $0.items.map(\.line)) }
    }

    struct Entry: Equatable {
        let line: String
        var children = [String]()
    }

    static func entries(_ text: String) -> [(title: String, items: [Entry])] {
        var result = [(title: String, items: [Entry])]()
        for raw in text.components(separatedBy: "\n") {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("## ") { result.append((String(line.dropFirst(3)), [])); continue }
            guard line.hasPrefix("- "), !result.isEmpty else { continue }
            let indented = raw.hasPrefix(" ") || raw.hasPrefix("\t")
            if indented, !result[result.count - 1].items.isEmpty {
                result[result.count - 1].items[result[result.count - 1].items.count - 1].children.append(String(line.dropFirst(2)))
            } else {
                result[result.count - 1].items.append(Entry(line: String(line.dropFirst(2))))
            }
        }
        return result
    }

    /// "Version 0.3.2", or a heading that is no number as it is ("Next version").
    static func label(_ heading: String) -> String {
        heading.first?.isNumber == true ? "Version " + heading : heading
    }

    /// The first sentence (what one reads closed), and the rest (opened). A first sentence longer than one glance is cut
    /// at a word.
    static func split(_ text: String) -> (summary: String, rest: String) {
        let ends = sentenceEnds(text)
        let cut = ends.first ?? text.endIndex
        var summary = String(text[..<cut]).trimmingCharacters(in: .whitespaces)
        var rest = String(text[cut...]).trimmingCharacters(in: .whitespaces)
        if summary.count > 150 {
            let words = summary.prefix(140).split(separator: " ").dropLast()
            rest = String(summary.dropFirst(words.joined(separator: " ").count)).trimmingCharacters(in: .whitespaces) + (rest.isEmpty ? "" : " " + rest)
            summary = words.joined(separator: " ") + " …"
        }
        return (summary, rest)
    }

    /// The rest of an entry as short points, one sentence each: easier to read than one block.
    static func points(_ text: String) -> [String] {
        var result = [String](), start = text.startIndex
        for end in sentenceEnds(text) + [text.endIndex] where start < end {
            let sentence = text[start..<end].trimmingCharacters(in: .whitespaces)
            if !sentence.isEmpty { result.append(sentence) }
            start = end
        }
        return result
    }

    /// Where sentences end: after ". ", "! " or "? " outside brackets and quotes, followed by a capital (or a quote,
    /// a digit, bold). Not after a single letter ("z. B.", "e.g.").
    private static func sentenceEnds(_ text: String) -> [String.Index] {
        var ends = [String.Index](), depth = 0, quoted = false
        let chars = Array(text.indices)
        for (n, index) in chars.enumerated() {
            let c = text[index]
            if "([".contains(c) { depth += 1 } else if ")]".contains(c) { depth = max(0, depth - 1) }
            if c == "„" { quoted = true } else if c == "“" || c == "\"" { quoted.toggle() } else if c == "\u{201D}" { quoted = false }
            guard ".!?".contains(c), depth == 0, !quoted, n + 2 < chars.count, text[chars[n + 1]] == " " else { continue }
            let next = text[chars[n + 2]]
            guard next.isUppercase || next.isNumber || "\"„“*⌘".contains(next) else { continue }
            if c == ".", n >= 1, text[chars[n - 1]].isLetter, n < 2 || !text[chars[n - 2]].isLetter { continue }
            ends.append(chars[n + 2])
        }
        return ends
    }

    /// Markdown in a line (bold, code), shown as such.
    static func styled(_ text: String) -> Text {
        if let rich = try? AttributedString(markdown: text, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)) { return Text(rich) }
        return Text(text)
    }

    var body: some View {
        let sections = Self.entries(Feedback.changelog)
        VStack(spacing: 0) {
            header(version: sections.first?.title)
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    if let latest = sections.first {
                        ForEach(Array(latest.items.enumerated()), id: \.offset) { index, entry in row(entry, index: index) }
                    }
                    if sections.count > 1 { earlier(sections.dropFirst().map { (title: $0.title, items: $0.items.map(\.line)) }) }
                }.padding(.horizontal, 18).padding(.vertical, 14)
                    // The window grows with its content, so the latest version is readable without scrolling;
                    // only very long lists (or unfolded earlier versions) scroll.
                    .background(GeometryReader { area in Color.clear.preference(key: ContentHeight.self, value: area.size.height) })
            }
            .frame(height: min(max(contentHeight, 120), Self.tallest))
            .onPreferenceChange(ContentHeight.self) { contentHeight = $0 }
            Rectangle().fill(Desk.rule).frame(height: 1)
            HStack {
                Text(t("You are using Mochi Squad \(Feedback.appVersion).", "Du nutzt Mochi Squad \(Feedback.appVersion)."))
                    .font(.system(size: 12)).foregroundStyle(Desk.dim)
                Spacer()
                Button(t("Done", "Fertig")) { dismiss() }.buttonStyle(.primaryPill).keyboardShortcut(.defaultAction)
            }.padding(.horizontal, 22).padding(.vertical, 14)
        }.frame(width: 520)
    }

    private func header(version: String?) -> some View {
        HStack(spacing: 16) {
            RocketGlyph().foregroundStyle(.white).frame(width: 30, height: 30)
                .frame(width: 60, height: 60).background(Color.white.opacity(0.16), in: Circle())
                .overlay { Circle().strokeBorder(Color.white.opacity(0.22)) }
            VStack(alignment: .leading, spacing: 4) {
                Text(t("What's new", "Was ist neu")).font(.system(size: 24, weight: .bold)).foregroundStyle(.white)
                if let version {
                    Text(Self.label(version)).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(.white)
                        .padding(.horizontal, 9).frame(height: 22).background(Color.white.opacity(0.18), in: Capsule())
                }
            }
            Spacer()
        }
        .padding(.horizontal, 24).padding(.vertical, 22)
        .background(LinearGradient(colors: [Desk.rgb(47, 107, 255), Desk.rgb(118, 84, 240)], startPoint: .topLeading, endPoint: .bottomTrailing))
    }

    /// One change: its sign, its name and one short sentence; a click opens the rest (and the points under it).
    private func row(_ entry: Entry, index: Int) -> some View {
        let item = ChangeItem(entry.line)
        let parts = Self.split(item.text)
        let open = opened.contains(index)
        let more = !parts.rest.isEmpty || !entry.children.isEmpty
        return Button {
            guard more else { return }
            withAnimation(.easeInOut(duration: 0.2)) { if open { opened.remove(index) } else { opened.insert(index) } }
        } label: {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: item.symbol).font(.system(size: 14, weight: .medium)).foregroundStyle(Desk.accent)
                    .frame(width: 36, height: 36).background(Desk.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    if let title = item.title { Text(title).font(.system(size: 14, weight: .semibold)).foregroundStyle(Desk.text) }
                    Self.styled(parts.summary).font(.system(size: 13)).foregroundStyle(Desk.dim).lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                    if open {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(Array((Self.points(parts.rest) + entry.children).enumerated()), id: \.offset) { _, child in
                                let sub = ChangeItem(child)
                                HStack(alignment: .firstTextBaseline, spacing: 8) {
                                    Circle().fill(Desk.faint).frame(width: 4, height: 4).alignmentGuide(.firstTextBaseline) { $0[.bottom] + 4 }
                                    (sub.title.map { Text($0 + ": ").bold().foregroundColor(Desk.text) } ?? Text(""))
                                        + Self.styled(sub.text).foregroundColor(Desk.dim)
                                }
                                .font(.system(size: 12.5)).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
                            }
                        }.padding(.top, 6).transition(.opacity)
                    }
                }
                Spacer(minLength: 0)
                if more {
                    Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold)).foregroundStyle(Desk.faint)
                        .rotationEffect(.degrees(open ? 90 : 0)).padding(.top, 4)
                }
            }
            .padding(.horizontal, 10).padding(.vertical, 10)
            .background(open ? Desk.card : .clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(more ? (open ? t("Fold", "Zuklappen") : t("Read more", "Mehr lesen")) : "")
    }

    private func earlier(_ sections: [(title: String, items: [String])]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Button { withAnimation(.easeInOut(duration: 0.2)) { showEarlier.toggle() } } label: {
                HStack(spacing: 6) {
                    Text(t("Earlier versions", "Frühere Versionen")).font(.system(size: 12.5, weight: .medium))
                    Image(systemName: showEarlier ? "chevron.down" : "chevron.right").font(.system(size: 9.5, weight: .semibold))
                }.foregroundStyle(Desk.dim).contentShape(Rectangle())
            }.buttonStyle(.press)
            if showEarlier {
                ForEach(Array(sections.enumerated()), id: \.offset) { _, section in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(Self.label(section.title)).font(.system(size: 12.5, weight: .semibold))
                        ForEach(section.items, id: \.self) { line in
                            let item = ChangeItem(line)
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text("•").foregroundStyle(Desk.faint)
                                Text((item.title.map { $0 + ": " } ?? "") + item.text).font(.system(size: 12.5)).foregroundStyle(Desk.dim)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }.padding(12).frame(maxWidth: .infinity, alignment: .leading).field(12)
                }
            }
        }.padding(.horizontal, 8).padding(.top, 14)
    }
}
