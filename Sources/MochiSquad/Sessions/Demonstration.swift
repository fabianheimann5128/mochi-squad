import AppKit
import Foundation

// "Show me once": the user does a task once on the Mac while their Mochi watches; the agent turns what it saw into a
// skill. This file holds what can be checked without the screen: what a recording keeps, what it never keeps, its
// limits, where it lives, and the message and answer exchanged with the agent. The watching itself is in DemoCapture.

/// One thing that happened while the user showed a task.
struct DemoEvent: Codable, Equatable, Identifiable {
    enum Kind: String, Codable { case click, app, field, file, page, hidden, result }
    var id = UUID()
    /// Seconds since the recording began (pauses not counted).
    var time: Double
    var kind: Kind
    /// The app it happened in, by name.
    var app: String
    var window: String?
    /// What was clicked or typed into, as the Mac's accessibility describes it: "button", "Save"; "text field", "Amount".
    var role: String?
    var label: String?
    /// The text a field held when the user left it (never from a secure field, never a secret).
    var value: String?
    /// The page address in a browser.
    var url: String?
    /// A file that appeared or was renamed, as a path starting at the home folder ("~/Documents/…").
    var path: String?
    /// The picture taken at this moment, by file name in the recording's folder.
    var shot: String?
}

/// What was said while showing, with the time it was said.
struct DemoNarration: Codable, Equatable {
    var time: Double
    var text: String
}

/// A whole recording.
struct DemoLog: Codable, Equatable {
    var id: UUID
    var agent: UUID
    var started: Date
    var duration: Double = 0
    var events = [DemoEvent]()
    var narration = [DemoNarration]()
    /// Something was left out on purpose (a password field, a password app): said in the summary, never shown.
    var hiddenMoments = 0

    var shots: [String] { events.compactMap(\.shot) }
    /// Steps the user would count: clicks, typed fields, files, app and page changes.
    var steps: Int { events.filter { $0.kind != .hidden }.count }
}

/// What a recording never keeps, and what it hides before anything leaves the Mac.
@MainActor enum DemoPrivacy {
    /// Apps whose windows are never pictured or described: password managers, the keychain, Mochi Squad itself.
    static let privateApps: Set<String> = [
        "com.apple.keychainaccess", "com.apple.Passwords", "com.apple.systempreferences.passwords",
        "com.1password.1password", "com.agilebits.onepassword7", "com.agilebits.onepassword-osx",
        "com.bitwarden.desktop", "com.dashlane.dashlanephonefinal", "com.lastpass.LastPass", "com.lastpass.lastpassmacdesktop",
        "com.keepassxc.keepassxc", "org.keepassxc.keepassxc", "com.enpass.Enpass", "com.nordpass.macos.NordPass",
        "com.proton.pass", "me.proton.pass.electron", "com.keeper.KeeperDesktop", "com.apple.SecurityAgent",
        "com.apple.coreservices.uiagent", "dev.mochisquad.app", "dev.mochisquad.test"]

    static func isPrivateApp(_ bundle: String?) -> Bool {
        guard let bundle else { return false }
        return privateApps.contains(bundle) || privateApps.contains(bundle.lowercased())
    }

    /// A field whose content is never read: secure text fields, and fields named like a password or code.
    static func isSecureField(role: String?, subrole: String?, label: String?) -> Bool {
        if subrole == "AXSecureTextField" || role == "AXSecureTextField" { return true }
        guard let label = label?.lowercased() else { return false }
        return ["password", "passwort", "kennwort", "passcode", "pin", "tan", "one-time", "einmalcode", "2fa", "cvc", "cvv", "security code",
                "sicherheitscode", "kartenprüfnummer"].contains { label.contains($0) }
    }

    /// The text that may be kept of what the user typed or the app showed: secrets make it go entirely (nil), card
    /// numbers and IBANs are masked, and it is cut to a length that describes a step, not a document.
    static func clean(_ text: String?, limit: Int = 240) -> String? {
        guard var text = text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return nil }
        if MemoryStore.looksSecret(text) || looksSecret(text) { return nil }
        text = masked(text)
        return text.count > limit ? String(text.prefix(limit)) + "…" : text
    }

    /// Patterns beyond Mochi Memory's: tokens in the forms the history reader hides (scripts/history.py).
    static func looksSecret(_ text: String) -> Bool {
        let patterns = [#"github_pat_[A-Za-z0-9_]{16,}"#, #"eyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]*"#,
                        #"(?i)\b(bearer|basic)\s+[A-Za-z0-9._~+/=-]{6,}"#,
                        #"(?i)--?(token|password|passwd|secret|api-key|auth)\b[= ]?\s*\S+"#,
                        #"(?<![\w/.-])(?=[A-Za-z0-9+/_=-]*\d)(?=[A-Za-z0-9+/_=-]*[A-Za-z])[A-Za-z0-9+/_=-]{32,}"#]
        return patterns.contains { text.range(of: $0, options: .regularExpression) != nil }
    }

    /// Card numbers (13 to 19 digits that pass the Luhn check) and IBANs become •••• with the last four kept.
    static func masked(_ text: String) -> String {
        var result = text
        for pattern in [#"\b(?:\d[ -]?){12,18}\d\b"#, #"\b[A-Z]{2}\d{2}(?: ?[A-Z0-9]{4}){2,7}(?: ?[A-Z0-9]{1,3})?\b"#] {
            guard let regex = try? NSRegularExpression(pattern: pattern) else { continue }
            for match in regex.matches(in: result, range: NSRange(result.startIndex..., in: result)).reversed() {
                guard let range = Range(match.range, in: result) else { continue }
                let found = String(result[range])
                let digits = found.filter(\.isNumber)
                let isCard = pattern.hasPrefix(#"\b(?:\d"#)
                if isCard, !luhn(digits) { continue }
                let tail = String(found.filter { !$0.isWhitespace && $0 != "-" }.suffix(4))
                result.replaceSubrange(range, with: "•••• " + tail)
            }
        }
        return result
    }

    static func luhn(_ digits: String) -> Bool {
        guard (13...19).contains(digits.count) else { return false }
        var sum = 0
        for (index, char) in digits.reversed().enumerated() {
            guard var value = char.wholeNumberValue else { return false }
            if index % 2 == 1 { value *= 2; if value > 9 { value -= 9 } }
            sum += value
        }
        return sum % 10 == 0
    }

    /// A path for the log: starting at the home folder, never naming the user's account.
    static func homePath(_ url: URL, home: URL = FileManager.default.homeDirectoryForCurrentUser) -> String {
        let path = url.standardizedFileURL.path, base = home.standardizedFileURL.path
        return path.hasPrefix(base + "/") ? "~" + path.dropFirst(base.count) : path
    }

    /// Page addresses without what could identify a session: no query, no fragment, no user or password.
    static func cleanURL(_ text: String?) -> String? {
        guard let text, var parts = URLComponents(string: text), let scheme = parts.scheme?.lowercased(),
              ["http", "https"].contains(scheme) else { return nil }
        parts.query = nil; parts.fragment = nil; parts.user = nil; parts.password = nil
        return parts.string
    }
}

/// How much a recording may take.
enum DemoLimits {
    /// Fifteen minutes of showing, pauses not counted.
    static let duration: Double = 15 * 60
    static let shots = 150
    static let events = 600
    /// The longer side of a picture, in pixels.
    static let pixels: CGFloat = 1280
    /// At most one picture per this many seconds (a burst of clicks gives one picture).
    static let shotGap: Double = 0.6
    /// The overlay warns this long before the end.
    static let warning: Double = 60
}

/// A recording on its way: the folder with its log and pictures, filled by the watcher and checked against the limits.
/// Not tied to the screen, so the rules are tested without one.
@MainActor final class DemoSession: ObservableObject {
    enum State: Equatable { case recording, paused, finished, cancelled, full(String) }
    @Published private(set) var log: DemoLog
    @Published private(set) var state = State.recording
    let folder: URL
    private var lastShot: Double = -.infinity

    /// `root`: where recordings live (the app data; agents cannot read it).
    init(agent: UUID, root: URL = AppPaths.folder("demos"), now: Date = Date()) throws {
        let id = UUID()
        log = DemoLog(id: id, agent: agent, started: now)
        folder = root.appendingPathComponent(id.uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
    }

    var active: Bool { state == .recording }
    var shotCount: Int { log.shots.count }
    var remaining: Double { max(0, DemoLimits.duration - log.duration) }

    /// Time passes only while recording.
    func tick(_ seconds: Double) {
        guard state == .recording else { return }
        log.duration += seconds
        if log.duration >= DemoLimits.duration { state = .full(t("The recording reached 15 minutes.", "Die Aufnahme hat 15 Minuten erreicht.")) }
    }

    /// Whether a picture may be taken now (limits and the gap between two pictures).
    func wantsShot() -> Bool {
        state == .recording && shotCount < DemoLimits.shots && log.duration - lastShot >= DemoLimits.shotGap - 0.001
    }

    /// Notes an event; with `image`, its picture is kept (made smaller first). Private moments are counted, not kept.
    @discardableResult
    func add(_ event: DemoEvent, image: CGImage? = nil, force: Bool = false) -> Bool {
        guard state == .recording else { return false }
        guard log.events.count < DemoLimits.events else { state = .full(t("The recording has as many steps as it can take.", "Die Aufnahme hat so viele Schritte, wie sie fassen kann.")); return false }
        var event = event
        event.time = log.duration
        if event.kind == .hidden {
            log.hiddenMoments += 1
            // One line says something was left out; nothing of it is kept.
            event = DemoEvent(time: event.time, kind: .hidden, app: "")
        } else {
            event.value = DemoPrivacy.clean(event.value)
            event.label = DemoPrivacy.clean(event.label, limit: 120)
            event.window = DemoPrivacy.clean(event.window, limit: 120)
            event.url = DemoPrivacy.cleanURL(event.url)
            if let image, force ? shotCount < DemoLimits.shots : wantsShot(), let name = keep(image) { event.shot = name; lastShot = log.duration }
        }
        // Two clicks on the same thing in a row say nothing new.
        if let last = log.events.last, last.kind == event.kind, last.kind == .click, last.label == event.label, last.app == event.app,
           event.shot == nil, event.time - last.time < 1 { return false }
        log.events.append(event)
        if shotCount >= DemoLimits.shots, state == .recording {
            state = .full(t("The recording has 150 pictures, as many as it takes.", "Die Aufnahme hat 150 Bilder, mehr fasst sie nicht."))
        }
        save()
        return true
    }

    /// What the user said, with the time it was said.
    func narrate(_ text: String, at time: Double? = nil) {
        guard state != .cancelled, state != .finished, let clean = DemoPrivacy.clean(text, limit: 2000) else { return }
        log.narration.append(DemoNarration(time: time ?? log.duration, text: clean))
        log.narration.sort { $0.time < $1.time }
        save()
    }

    func pause() { if state == .recording { state = .paused } }
    func resume() { if state == .paused { state = .recording } }

    func finish() {
        guard state != .cancelled else { return }
        state = .finished
        save()
    }

    /// Ends without keeping anything: the folder goes with every picture.
    func cancel() {
        state = .cancelled
        try? FileManager.default.removeItem(at: folder)
    }

    /// Takes a picture out of the recording before it is sent (the user's choice in the preview).
    func removeShot(_ name: String) {
        guard let index = log.events.firstIndex(where: { $0.shot == name }) else { return }
        log.events[index].shot = nil
        try? FileManager.default.removeItem(at: folder.appendingPathComponent(name))
        save()
    }

    private func keep(_ image: CGImage) -> String? {
        let name = String(format: "shot-%03d.jpg", shotCount + 1)
        guard let data = DemoSession.jpeg(image) else { return nil }
        do {
            try data.write(to: folder.appendingPathComponent(name), options: .atomic)
            try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: folder.appendingPathComponent(name).path)
            return name
        } catch { return nil }
    }

    private func save() { try? JSONFile.save(log, to: folder.appendingPathComponent("log.json")) }

    /// A picture at most `DemoLimits.pixels` on its longer side, as JPEG.
    nonisolated static func jpeg(_ image: CGImage, quality: CGFloat = 0.7) -> Data? {
        let scale = min(1, DemoLimits.pixels / CGFloat(max(image.width, image.height)))
        let width = max(1, Int(CGFloat(image.width) * scale)), height = max(1, Int(CGFloat(image.height) * scale))
        guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let small = context.makeImage() else { return nil }
        return NSBitmapImageRep(cgImage: small).representation(using: .jpeg, properties: [.compressionFactor: quality])
    }
}

/// What goes to the agent and what comes back.
@MainActor enum DemoBrief {
    /// The steps as the agent reads them, one line each, with the time, the picture and what was said around it.
    static func steps(_ log: DemoLog) -> String {
        var lines = [String]()
        var said = log.narration[...]
        for (index, event) in log.events.enumerated() {
            while let first = said.first, first.time <= event.time {
                lines.append("    (said at \(clock(first.time))): \"\(first.text)\"")
                said = said.dropFirst()
            }
            var line = "\(index + 1). [\(clock(event.time))] "
            switch event.kind {
            case .click: line += "Clicked \(describe(event)) in \(event.app)"
            case .app: line += "Switched to \(event.app)"
            case .field: line += "Entered \(event.value.map { "\"\($0)\"" } ?? "text") into \(describe(event)) in \(event.app)"
            case .file: line += "A file appeared: \(event.path ?? "?")"
            case .page: line += "Opened the page \(event.url ?? "?") in \(event.app)"
            case .hidden: line += "(Something private here was left out of the recording on purpose.)"
            case .result: line += "Pressed Done. This is how \(event.app) looked at the end (the result)"
            }
            if let window = event.window, event.kind != .hidden { line += " — window \"\(window)\"" }
            if let url = event.url, event.kind != .page { line += " — page \(url)" }
            if let shot = event.shot { line += " — picture \(shot)" }
            lines.append(line)
        }
        for rest in said { lines.append("    (said at \(clock(rest.time))): \"\(rest.text)\"") }
        return lines.joined(separator: "\n")
    }

    static func clock(_ seconds: Double) -> String { String(format: "%d:%02d", Int(seconds) / 60, Int(seconds) % 60) }

    private static func describe(_ event: DemoEvent) -> String {
        let role = event.role.map(readableRole) ?? "something"
        guard let label = event.label, !label.isEmpty else { return "a " + role }
        return "the \(role) \"\(label)\""
    }

    static func readableRole(_ role: String) -> String {
        let known = ["AXButton": "button", "AXTextField": "text field", "AXTextArea": "text area", "AXCell": "cell", "AXRow": "row",
                     "AXLink": "link", "AXMenuItem": "menu item", "AXMenuBarItem": "menu", "AXCheckBox": "checkbox",
                     "AXPopUpButton": "pop-up menu", "AXComboBox": "combo box", "AXStaticText": "text", "AXImage": "image",
                     "AXTab": "tab", "AXRadioButton": "option", "AXOutlineRow": "row", "AXGroup": "area", "AXWebArea": "web page",
                     "AXTable": "table", "AXList": "list", "AXSearchField": "search field", "AXToolbar": "toolbar"]
        return known[role] ?? role.replacingOccurrences(of: "AX", with: "").lowercased()
    }

    nonisolated static let fence = "mochi-skill"

    /// The message for the agent: what happened, where the pictures are, and what to answer.
    static func message(_ log: DemoLog, owner: String, files: [String], language: Language) -> String {
        let pictures = files.filter { $0.hasSuffix(".jpg") }
        let summaryLanguage = language == .de ? "German" : "English"
        return RelayedMessage.appPrefix + """
        \(owner) just showed you a task once on this Mac, so that you can do it yourself from now on. You watched: below is \
        what happened, step by step, with what \(owner) said while doing it. The pictures are in the project folder \
        (\(pictures.count) of them, named in the steps; read them, they show what the text cannot). \
        \(log.hiddenMoments > 0 ? "\(log.hiddenMoments) private moment(s) (a password field or a password app) were left out on purpose; never ask for them. " : "")
        Understand the task, not the clicks: what is it for, what starts it, what changes each time (the newest invoice, \
        today's date), what the result must be, and what can go wrong. Do not plan to repeat click positions; plan the \
        most robust way (files, the web, connected services), using the screen only where nothing else works.

        Answer \(owner) in \(summaryLanguage), in plain words without technical terms:
        1. One sentence on when this is done ("Whenever …").
        2. The steps, numbered, short.
        3. What changes each time.
        4. If something is unclear, exactly one question, the most important one.
        Then, at the very end, the skill in a fenced block that starts with ```\(fence) and ends with ```. It is a complete \
        SKILL.md, written in \(summaryLanguage) for \(owner) to read: front matter with name (a short title of the task, \
        three to five words, e.g. "\(language == .de ? "Telekom-Rechnung ablegen" : "File the phone bill")") and description \
        (when to use it, one or two sentences), then the sections with exactly these English headings: "## Goal", \
        "## Trigger", "## Inputs that change each time", "## Steps" \
        (numbered; mark each step [alone] if you can do it without the screen, or [screen] if it needs the screen, or \
        [ask] if \(owner) must decide), "## Done when", "## When something looks different" (ask instead of guessing; never \
        pay, send, publish or delete without asking first). No passwords, no personal data beyond what the task needs. \
        Do not start the task now.

        Steps (\(DemoBrief.clock(log.duration)) of showing):
        \(steps(log))
        """ + Attachments.marker + files.map { "- " + $0 }.joined(separator: "\n")
    }

    /// The skill in an answer: the text of the last ```mochi-skill block, if it has a name.
    nonisolated static func skill(in answer: String) -> (text: String, name: String, description: String)? {
        let pattern = "```" + fence + "[ \\t]*\\n([\\s\\S]*?)\\n```"
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.matches(in: answer, range: NSRange(answer.startIndex..., in: answer)).last,
              let range = Range(match.range(at: 1), in: answer) else { return nil }
        let text = String(answer[range]).trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.count <= 40_000, let head = SkillStore.parse(text) else { return nil }
        return (text + "\n", head.name, head.description)
    }

    /// An answer as the chat shows it: the skill block goes, the card stands in for it.
    nonisolated static func withoutSkill(_ answer: String) -> String {
        answer.replacingOccurrences(of: "```" + fence + "[ \\t]*\\n[\\s\\S]*?\\n```", with: "", options: .regularExpression)
            .replacingOccurrences(of: "(?im)^[ \\t]*" + trialMark + ".*$", with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// How a trial run ends: the agent's last line says whether it worked ("mochi-trial: done") or where it got stuck
    /// ("mochi-trial: stuck: <why>"). The line is for the app; the chat leaves it out.
    nonisolated static let trialMark = "mochi-trial:"
    enum Trial: Equatable { case passed, stuck(String) }

    nonisolated static func trial(in answer: String) -> Trial? {
        let lines = answer.components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
        guard let line = lines.last(where: { $0.lowercased().hasPrefix(trialMark) }) else { return nil }
        let rest = line.dropFirst(trialMark.count).trimmingCharacters(in: .whitespaces)
        if rest.lowercased().hasPrefix("done") { return .passed }
        if rest.lowercased().hasPrefix("stuck") {
            let why = rest.dropFirst("stuck".count).trimmingCharacters(in: CharacterSet(charactersIn: " :–-"))
            return .stuck(String(why.prefix(300)))
        }
        return nil
    }

    /// The trial run asked for in the chat (shown as the user's message).
    static func trialRequest(skill: String) -> String {
        t("Please do “\(skill)” once now, while I watch. Before you start, tell me for each step whether you can do it alone or need me. Ask me before you pay, send, publish or delete anything. At the very end, write one line on its own: “\(trialMark) done” if everything worked, or “\(trialMark) stuck: ” and in a few words where it got stuck.",
          "Mach „\(skill)“ bitte jetzt einmal, während ich zuschaue. Sag mir vorher bei jedem Schritt, ob du ihn allein schaffst oder mich brauchst. Frag mich, bevor du etwas bezahlst, abschickst, veröffentlichst oder löschst. Schreib ganz am Ende eine eigene Zeile: „\(trialMark) done“, wenn alles geklappt hat, oder „\(trialMark) stuck: “ und in wenigen Worten, woran es hing.")
    }

    /// The routine made of a learned skill: what it does each time, and what the user should know before choosing when.
    /// Routines never operate the screen (SECURITY.md): steps that need it stay with the user, and the routine says so.
    static func routine(skill: String, text: String) -> (task: String, note: String) {
        let steps = skillSteps(text)
        let screen = steps.enumerated().filter { $0.element.mark == "screen" }.map { "\($0.offset + 1)" }
        let trigger = section("Trigger", in: text)
        var task = t("Do “\(skill)” as you learned it (your skill of that name). Ask me before you pay, send, publish or delete anything.",
                     "Erledige „\(skill)“ so, wie du es gelernt hast (dein Skill mit diesem Namen). Frag mich, bevor du etwas bezahlst, abschickst, veröffentlichst oder löschst.")
        var notes = [t("Learned by watching you. Choose when it should run.", "Gelernt, indem du es vorgemacht hast. Wähl, wann es laufen soll.")]
        if let trigger { notes.append(t("When, as the agent understood it: \(trigger)", "Wann, wie der Agent es verstanden hat: \(trigger)")) }
        if !screen.isEmpty {
            let list = screen.joined(separator: ", ")
            task += " " + t("Routines do not operate the screen: do every other step, and for step \(list) tell me what is left for me to do.",
                            "Routinen bedienen nicht den Bildschirm: Erledige alle anderen Schritte und sag mir bei Schritt \(list), was für mich übrig bleibt.")
            notes.append(t("Step \(list) needs the screen. Routines never operate it, so that part stays with you: the agent tells you what is left.",
                           "Schritt \(list) braucht den Bildschirm. Routinen bedienen ihn nie, darum bleibt dieser Teil bei dir: Der Agent sagt dir, was übrig ist."))
        }
        return (task, notes.joined(separator: " "))
    }

    /// The skill with one of its steps changed (`text`) or taken out (nil); the other steps keep their marks and are
    /// numbered again.
    nonisolated static func replacingStep(_ index: Int, with text: String?, in skill: String) -> String {
        var lines = skill.components(separatedBy: "\n"), inSteps = false, number = 0, found = 0
        var result = [String]()
        for line in lines {
            let bare = line.trimmingCharacters(in: .whitespaces)
            if bare.hasPrefix("## ") { inSteps = bare.lowercased().hasPrefix("## steps") }
            if inSteps, let dot = bare.firstIndex(of: "."), !bare[..<dot].isEmpty, bare[..<dot].allSatisfy(\.isNumber) {
                defer { found += 1 }
                var body = String(bare[bare.index(after: dot)...]).trimmingCharacters(in: .whitespaces)
                if found == index {
                    guard let text = text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { continue }
                    let mark = ["[alone]", "[screen]", "[ask]"].first { body.lowercased().hasPrefix($0) }
                    body = (mark.map { $0 + " " } ?? "") + text.components(separatedBy: .newlines).joined(separator: " ")
                }
                number += 1
                result.append("\(number). " + body)
                continue
            }
            result.append(line)
        }
        lines = result
        return lines.joined(separator: "\n")
    }

    /// The text of a "## Name" section of a skill, in one line.
    nonisolated static func section(_ name: String, in text: String) -> String? {
        var inside = false, lines = [String]()
        for line in text.components(separatedBy: "\n") {
            let bare = line.trimmingCharacters(in: .whitespaces)
            if bare.hasPrefix("## ") { if inside { break }; inside = bare.dropFirst(3).lowercased() == name.lowercased(); continue }
            if inside, !bare.isEmpty { lines.append(bare.hasPrefix("- ") ? String(bare.dropFirst(2)) : bare) }
        }
        let joined = lines.joined(separator: " ")
        return joined.isEmpty ? nil : String(joined.prefix(240))
    }

    /// The steps of a skill, for the card: the numbered lines under "## Steps", with their marks.
    nonisolated static func skillSteps(_ text: String) -> [(text: String, mark: String?)] {
        var inSteps = false, steps = [(text: String, mark: String?)]()
        for line in text.components(separatedBy: "\n") {
            let bare = line.trimmingCharacters(in: .whitespaces)
            if bare.hasPrefix("## ") { inSteps = bare.lowercased().hasPrefix("## steps"); continue }
            guard inSteps, let dot = bare.firstIndex(of: "."), bare[..<dot].allSatisfy(\.isNumber), !bare[..<dot].isEmpty else { continue }
            var body = bare[bare.index(after: dot)...].trimmingCharacters(in: .whitespaces)
            var mark: String?
            for candidate in ["alone", "screen", "ask"] where body.lowercased().contains("[\(candidate)]") {
                mark = candidate
                body = body.replacingOccurrences(of: "[\(candidate)]", with: "", options: .caseInsensitive).trimmingCharacters(in: .whitespaces)
            }
            steps.append((body, mark))
        }
        return steps
    }
}

/// Moving a recording to the agent and clearing it away again.
@MainActor enum DemoHandOff {
    /// Copies the log (as text) and the pictures into the squad's attachments, where the agent can read them.
    /// Returns the relative paths, in the order of the steps.
    static func stage(_ session: DemoSession, project: URL, owner: String) throws -> [String] {
        let fm = FileManager.default
        let scratch = fm.temporaryDirectory.appendingPathComponent("mochi-demo-" + UUID().uuidString, isDirectory: true)
        try fm.createDirectory(at: scratch, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        defer { try? fm.removeItem(at: scratch) }
        let steps = scratch.appendingPathComponent("demonstration-steps.txt")
        try DemoBrief.steps(session.log).write(to: steps, atomically: true, encoding: .utf8)
        let pictures = session.log.shots.map { session.folder.appendingPathComponent($0) }.filter { fm.fileExists(atPath: $0.path) }
        return try Attachments.stage([steps] + pictures, in: project)
    }

    /// Removes the staged copies (only inside the squad's attachments) and, unless kept, the recording itself.
    static func clear(staged: [String], project: URL, recording: URL?, keep: Bool) {
        for relative in staged {
            if let file = Attachments.resolve(relative, in: project) { try? FileManager.default.removeItem(at: file) }
        }
        if !keep, let recording { try? FileManager.default.removeItem(at: recording) }
    }
}
