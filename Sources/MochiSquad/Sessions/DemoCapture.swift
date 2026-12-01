import AppKit
import ApplicationServices
import Carbon
import ScreenCaptureKit

/// The macOS permissions "Show me" needs: pictures of windows (Screen Recording) and what was clicked (Accessibility).
/// Asked for only when the user starts the first recording, after the card that explains why.
@MainActor enum DemoPermissions {
    static var screen: Bool { CGPreflightScreenCaptureAccess() }
    static var accessibility: Bool { AXIsProcessTrusted() }
    static var ready: Bool { screen && accessibility }

    /// Shows macOS's own questions (each only once; afterwards the settings are the way).
    static func ask() {
        if !accessibility {
            _ = AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
        }
        if !screen { _ = CGRequestScreenCaptureAccess() }
    }

    static func openSettings(screen: Bool) {
        let pane = screen ? "Privacy_ScreenCapture" : "Privacy_Accessibility"
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)") { NSWorkspace.shared.open(url) }
    }
}

/// Watches the Mac while the user shows a task and feeds what it sees into a `DemoSession`: clicks (what was clicked,
/// as the Mac's accessibility names it), app and page changes, what a field holds when the user leaves it, files that
/// appear, and a picture of the window at such moments. Never key strokes, never a secure field, never a password app,
/// never Mochi Squad itself. Every picture, the final one included, goes through `shoot`, which checks the whole
/// screen context first (DemoPrivacy.shotBlock) and leaves the picture out when it is private or cannot be told.
@MainActor final class DemoRecorder: ObservableObject {
    let session: DemoSession
    /// The latest step, in a few words, for the watching Mochi ("Clicked Save").
    @Published private(set) var latest: String?
    /// Counts up with every step, for the Mochi's little reaction.
    @Published private(set) var beat = 0

    private var monitors = [Any]()
    private var observers = [NSObjectProtocol]()
    private var timer: Timer?
    private var stream: FSEventStreamRef?
    private var focus: (element: AXUIElement, event: DemoEvent, initial: String)?
    private var lastURL: String?
    private var ticks = 0
    /// A picture is being made: a second one at the same moment would only show the same window.
    private var shooting = false
    private var seenFiles = Set<String>()
    private var narration = DemoNarrationTrack()
    private let own = ProcessInfo.processInfo.processIdentifier
    private let project: URL?

    init(session: DemoSession, project: URL?) {
        self.session = session
        self.project = project
    }

    func start() {
        // A hanging app never holds Mochi Squad up for long: every question to it gives up after a quarter second.
        AXUIElementSetMessagingTimeout(AXUIElementCreateSystemWide(), 0.25)
        if let monitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown], handler: { [weak self] _ in
            let point = NSEvent.mouseLocation
            Task { @MainActor in self?.clicked(at: point) }
        }) { monitors.append(monitor) }
        observers.append(NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            Task { @MainActor in self?.switched(to: app) }
        })
        let tick = Timer(timeInterval: 0.4, repeats: true) { [weak self] _ in Task { @MainActor in self?.poll() } }
        RunLoop.main.add(tick, forMode: .common)
        timer = tick
        watchFiles()
        if let app = NSWorkspace.shared.frontmostApplication, app.processIdentifier != own { switched(to: app) }
    }

    func stop() {
        leaveField()
        monitors.forEach(NSEvent.removeMonitor)
        monitors = []
        observers.forEach(NSWorkspace.shared.notificationCenter.removeObserver)
        observers = []
        timer?.invalidate(); timer = nil
        if let stream { FSEventStreamStop(stream); FSEventStreamInvalidate(stream); FSEventStreamRelease(stream) }
        stream = nil
        for line in narration.sentences() { session.narrate(line.text, at: line.time) }
    }

    /// Dictation's text so far: the time each new part was first heard is kept. Nothing while paused.
    func heard(_ text: String) {
        guard session.state == .recording else { return }
        narration.update(text, at: session.log.duration)
    }

    // MARK: What happens

    private func clicked(at point: NSPoint) {
        guard session.active else { return }
        let ax = Self.accessibilityPoint(point)
        var hit: AXUIElement?
        guard AXUIElementCopyElementAtPosition(AXUIElementCreateSystemWide(), Float(ax.x), Float(ax.y), &hit) == .success, let element = hit else { return }
        var pid: pid_t = 0
        AXUIElementGetPid(element, &pid)
        // Mochi Squad's own windows (the watching Mochi among them) are not part of the task.
        guard pid != own else { return }
        let app = NSRunningApplication(processIdentifier: pid)
        if DemoPrivacy.isPrivateApp(app?.bundleIdentifier) || IsSecureEventInputEnabled() { note(DemoEvent(time: 0, kind: .hidden, app: "")); return }
        let role = Self.string(element, kAXRoleAttribute), subrole = Self.string(element, kAXSubroleAttribute)
        let label = Self.label(of: element)
        if DemoPrivacy.isSecureField(role: role, subrole: subrole, label: label) { note(DemoEvent(time: 0, kind: .hidden, app: "")); return }
        let event = DemoEvent(time: 0, kind: .click, app: app?.localizedName ?? "?", window: Self.windowTitle(of: element),
                              role: role, label: label, url: Self.browserURL(pid: pid, bundle: app?.bundleIdentifier))
        capture(event, pid: pid, around: ax)
    }

    private func switched(to app: NSRunningApplication?) {
        guard session.active, let app, app.processIdentifier != own else { return }
        if DemoPrivacy.isPrivateApp(app.bundleIdentifier) { note(DemoEvent(time: 0, kind: .hidden, app: "")); return }
        let event = DemoEvent(time: 0, kind: .app, app: app.localizedName ?? "?", url: Self.browserURL(pid: app.processIdentifier, bundle: app.bundleIdentifier))
        lastURL = event.url ?? lastURL
        capture(event, pid: app.processIdentifier, around: nil)
    }

    /// Every 0.4 s: the time, the field the user is in (its content is noted when they leave it), the page in a browser.
    private func poll() {
        session.tick(0.4)
        guard session.active else { leaveField(); return }
        let system = AXUIElementCreateSystemWide()
        var value: CFTypeRef?
        let focused: AXUIElement? = AXUIElementCopyAttributeValue(system, kAXFocusedUIElementAttribute as CFString, &value) == .success
            && value.map({ CFGetTypeID($0) == AXUIElementGetTypeID() }) == true ? (value as! AXUIElement) : nil
        if let current = focus?.element, let focused, CFEqual(current, focused) {
            // Still in the same field: its latest content, unless secure input switched on meanwhile.
            if IsSecureEventInputEnabled() { focus = nil } else { focus?.event.value = Self.string(focused, kAXValueAttribute) }
        } else {
            leaveField()
            if let focused { enterField(focused) }
        }
        // A new page in the browser in front: looked for about once a second (it means walking the window's elements).
        ticks += 1
        guard ticks % 3 == 0 else { return }
        if let app = NSWorkspace.shared.frontmostApplication, app.processIdentifier != own,
           let url = Self.browserURL(pid: app.processIdentifier, bundle: app.bundleIdentifier), DemoPrivacy.cleanURL(url) != DemoPrivacy.cleanURL(lastURL) {
            lastURL = url
            capture(DemoEvent(time: 0, kind: .page, app: app.localizedName ?? "?", url: url), pid: app.processIdentifier, around: nil)
        }
    }

    private func enterField(_ element: AXUIElement) {
        var pid: pid_t = 0
        AXUIElementGetPid(element, &pid)
        guard pid != own, !IsSecureEventInputEnabled() else { return }
        let app = NSRunningApplication(processIdentifier: pid)
        guard !DemoPrivacy.isPrivateApp(app?.bundleIdentifier) else { return }
        let role = Self.string(element, kAXRoleAttribute), subrole = Self.string(element, kAXSubroleAttribute)
        guard let role, ["AXTextField", "AXTextArea", "AXComboBox", "AXSearchField"].contains(role) else { return }
        let label = Self.label(of: element)
        guard !DemoPrivacy.isSecureField(role: role, subrole: subrole, label: label) else { return }
        // Terminals and code editors: their text areas hold whole sessions and files; that something was typed is enough.
        if role == "AXTextArea", let bundle = app?.bundleIdentifier, Self.codeApps.contains(where: { bundle.hasPrefix($0) }) { return }
        let initial = Self.string(element, kAXValueAttribute) ?? ""
        // A label that is only the app's name says nothing about the field.
        let named = label == app?.localizedName ? nil : label
        focus = (element, DemoEvent(time: 0, kind: .field, app: app?.localizedName ?? "?", window: Self.windowTitle(of: element),
                                    role: role, label: named, value: initial), initial)
        follow(element, pid: pid)
    }

    /// macOS tells about every change of the field's text at once: what was typed right before the field closed (a
    /// file name in Finder, confirmed with Return) is not lost between two looks.
    private var observer: AXObserver?

    private func follow(_ element: AXUIElement, pid: pid_t) {
        unfollow()
        var created: AXObserver?
        let callback: AXObserverCallback = { _, element, _, info in
            guard let info else { return }
            let recorder = Unmanaged<DemoRecorder>.fromOpaque(info).takeUnretainedValue()
            let value = DemoRecorder.string(element, kAXValueAttribute)
            MainActor.assumeIsolated { recorder.fieldChanged(element, to: value) }
        }
        guard AXObserverCreate(pid, callback, &created) == .success, let made = created else { return }
        guard AXObserverAddNotification(made, element, kAXValueChangedNotification as CFString, Unmanaged.passUnretained(self).toOpaque()) == .success else { return }
        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(made), .defaultMode)
        observer = made
    }

    private func unfollow() {
        if let observer { CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .defaultMode) }
        observer = nil
    }

    private func fieldChanged(_ element: AXUIElement, to value: String?) {
        guard let current = focus?.element, CFEqual(current, element), !IsSecureEventInputEnabled() else { return }
        focus?.event.value = value
    }

    /// The field the user left: what it holds now, if they changed it.
    private func leaveField() {
        unfollow()
        guard var focus else { return }
        self.focus = nil
        // Read once more as the user leaves: what was typed since the last look (a fast typist) is in it too.
        if !IsSecureEventInputEnabled(), let last = Self.string(focus.element, kAXValueAttribute) { focus.event.value = last }
        guard session.active, let value = focus.event.value, value != focus.initial, !value.isEmpty else { return }
        var pid: pid_t = 0
        AXUIElementGetPid(focus.element, &pid)
        capture(focus.event, pid: pid, around: nil)
    }

    /// The app the user worked in last (not Mochi Squad): its window is the result when they press Done.
    private var lastApp: (pid: pid_t, name: String)?

    /// "Done": a last picture of the window the user worked in, so the result is in the recording too (what was typed
    /// into a table or a canvas, which the Mac's accessibility does not report as a field). The same check as for
    /// every other picture, with the page of a browser read again: left out, it says so.
    func closing() async {
        leaveField()
        guard session.active, let last = lastApp else { return }
        let (jpeg, skip) = await Self.shoot(pid: last.pid, around: nil, front: frontApp(),
                                            target: NSRunningApplication(processIdentifier: last.pid)?.bundleIdentifier)
        let event = Self.marked(DemoEvent(time: 0, kind: .result, app: last.name), skip)
        if session.add(event, jpeg: jpeg, force: true) {
            beat += 1
            if let skip { latest = skip.label }
        }
    }

    private func capture(_ event: DemoEvent, pid: pid_t, around point: CGPoint?) {
        if pid != own, event.kind != .hidden, event.kind != .file { lastApp = (pid, event.app) }
        // The moment of the step, before its picture is made: steps keep the order they happened in.
        let at = session.log.duration
        guard event.kind != .hidden, session.wantsShot(), !shooting else { note(event, at: at); return }
        shooting = true
        let front = frontApp(), target = NSRunningApplication(processIdentifier: pid)?.bundleIdentifier
        Task {
            let (jpeg, skip) = await Self.shoot(pid: pid, around: point, front: front, target: target)
            self.shooting = false
            self.note(Self.marked(event, skip), jpeg: jpeg, at: at)
        }
    }

    /// The app in front, unless it is Mochi Squad itself (its capsule is pressed without becoming the app in front,
    /// but a click on its Dock icon would make every picture count as one of a private app).
    private func frontApp() -> String? {
        guard let app = NSWorkspace.shared.frontmostApplication, app.processIdentifier != own else { return nil }
        return app.bundleIdentifier
    }

    /// The only way to a picture: the screen is checked first, and when the check says no (or cannot tell), there is
    /// no picture, only the reason. Checked once more right after the picture: secure input that switched on in
    /// between makes the picture go.
    static func shoot(pid: pid_t, around point: CGPoint?, front: String?, target: String?) async -> (jpeg: Data?, skipped: DemoShotSkip?) {
        let context = await Task.detached(priority: .userInitiated) { DemoScreenCheck.context(pid: pid, front: front, target: target) }.value
        if let skip = DemoPrivacy.shotBlock(context) { return (nil, skip) }
        let image = await picture(pid: pid, around: point)
        if IsSecureEventInputEnabled() { return (nil, .secureInput) }
        // Made smaller off the main thread: the window stays smooth while the user works.
        let jpeg = await Task.detached(priority: .userInitiated) { image.flatMap { DemoSession.jpeg($0) } }.value
        return (jpeg, nil)
    }

    /// A step whose picture was left out: it says why; a private moment keeps nothing but that.
    nonisolated static func marked(_ event: DemoEvent, _ skip: DemoShotSkip?) -> DemoEvent {
        guard let skip else { return event }
        if skip.hidesStep { return DemoEvent(time: event.time, kind: .hidden, app: "", skipped: skip) }
        var event = event
        event.skipped = skip
        return event
    }

    private func note(_ event: DemoEvent, jpeg: Data? = nil, at: Double? = nil) {
        guard session.add(event, jpeg: jpeg, at: at) else { return }
        beat += 1
        latest = event.skipped?.label ?? Self.short(event)
    }

    // MARK: Files

    private func watchFiles() {
        let home = FileManager.default.homeDirectoryForCurrentUser
        // Not the squad's folder: other agents may be writing there, and their files are no step of the user's.
        let paths = ["Downloads", "Desktop", "Documents"].map { home.appendingPathComponent($0).path }
            .filter { FileManager.default.fileExists(atPath: $0) }
        guard !paths.isEmpty else { return }
        var context = FSEventStreamContext(version: 0, info: Unmanaged.passUnretained(self).toOpaque(), retain: nil, release: nil, copyDescription: nil)
        let callback: FSEventStreamCallback = { _, info, count, paths, flags, _ in
            guard let info else { return }
            let recorder = Unmanaged<DemoRecorder>.fromOpaque(info).takeUnretainedValue()
            let list = Unmanaged<CFArray>.fromOpaque(paths).takeUnretainedValue() as? [String] ?? []
            var found = [String]()
            for index in 0..<min(count, list.count) {
                let flag = Int(flags[index])
                let made = flag & (kFSEventStreamEventFlagItemCreated | kFSEventStreamEventFlagItemRenamed) != 0
                if made, flag & kFSEventStreamEventFlagItemIsFile != 0 { found.append(list[index]) }
            }
            guard !found.isEmpty else { return }
            DispatchQueue.main.async { MainActor.assumeIsolated { recorder.filesAppeared(found) } }
        }
        let flags = UInt32(kFSEventStreamCreateFlagFileEvents | kFSEventStreamCreateFlagUseCFTypes | kFSEventStreamCreateFlagNoDefer)
        guard let created = FSEventStreamCreate(nil, callback, &context, paths as CFArray, FSEventStreamEventId(kFSEventStreamEventIdSinceNow), 0.3, flags) else { return }
        FSEventStreamSetDispatchQueue(created, .main)
        FSEventStreamStart(created)
        stream = created
    }

    private func filesAppeared(_ paths: [String]) {
        guard session.active else { return }
        for path in paths {
            let url = URL(fileURLWithPath: path)
            let parts = url.pathComponents
            // Hidden files, half-finished downloads and the app's own folders say nothing about the task.
            guard FileManager.default.fileExists(atPath: path), !parts.contains(where: { $0.hasPrefix(".") }),
                  !["download", "crdownload", "part", "tmp"].contains(url.pathExtension.lowercased()), seenFiles.insert(path).inserted else { continue }
            note(DemoEvent(time: 0, kind: .file, app: "Finder", path: DemoPrivacy.homePath(url)))
        }
    }

    // MARK: Reading the screen

    static func accessibilityPoint(_ point: NSPoint) -> CGPoint {
        let height = NSScreen.screens.first?.frame.height ?? 0
        return CGPoint(x: point.x, y: height - point.y)
    }

    nonisolated static func string(_ element: AXUIElement, _ attribute: String) -> String? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else { return nil }
        if let text = value as? String { return text.isEmpty ? nil : text }
        if let url = value as? URL { return url.absoluteString }
        return nil
    }

    nonisolated static func linked(_ element: AXUIElement, _ attribute: String) -> AXUIElement? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success, let value,
              CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }

    /// What the user would call the thing: its title, description, help, the text it shows, or its parent's title.
    nonisolated static func label(of element: AXUIElement) -> String? {
        for attribute in [kAXTitleAttribute, kAXDescriptionAttribute, "AXHelp", kAXPlaceholderValueAttribute] {
            if let text = string(element, attribute) { return text }
        }
        if string(element, kAXRoleAttribute) == "AXStaticText", let text = string(element, kAXValueAttribute) { return text }
        if let titled = linked(element, kAXTitleUIElementAttribute), let text = string(titled, kAXValueAttribute) ?? string(titled, kAXTitleAttribute) { return text }
        if let parent = linked(element, kAXParentAttribute) {
            for attribute in [kAXTitleAttribute, kAXDescriptionAttribute] { if let text = string(parent, attribute) { return text } }
        }
        return nil
    }

    nonisolated static func windowTitle(of element: AXUIElement) -> String? {
        linked(element, kAXWindowAttribute).flatMap { string($0, kAXTitleAttribute) }
    }

    /// Apps whose text areas are terminals or code: never read.
    nonisolated static let codeApps = ["com.apple.Terminal", "com.googlecode.iterm2", "dev.warp", "com.mitchellh.ghostty", "net.kovidgoyal.kitty",
                           "com.microsoft.VSCode", "com.todesktop", "com.apple.dt.Xcode", "com.jetbrains", "com.sublimetext", "com.panic.Nova",
                           "dev.zed.Zed", "co.zeit.hyper", "org.alacritty"]

    nonisolated static let browsers: Set<String> = ["com.apple.Safari", "com.google.Chrome", "company.thebrowser.Browser", "com.microsoft.edgemac",
                                        "com.brave.Browser", "org.mozilla.firefox", "com.operasoftware.Opera", "com.vivaldi.Vivaldi"]

    /// The page in a browser's front window, from its web area (no AppleScript, so no extra question to the user).
    nonisolated static func browserURL(pid: pid_t, bundle: String?) -> String? {
        guard let bundle, browsers.contains(bundle) else { return nil }
        let app = AXUIElementCreateApplication(pid)
        guard let window = linked(app, kAXFocusedWindowAttribute) else { return nil }
        var queue = [window], visited = 0
        while !queue.isEmpty, visited < 400 {
            let node = queue.removeFirst()
            visited += 1
            if string(node, kAXRoleAttribute) == "AXWebArea", let url = string(node, kAXURLAttribute) { return url }
            var children: CFTypeRef?
            if AXUIElementCopyAttributeValue(node, kAXChildrenAttribute as CFString, &children) == .success, let list = children as? [AXUIElement] {
                queue.append(contentsOf: list.prefix(40))
            }
        }
        return nil
    }

    /// A picture of the app's window that holds `point` (or its front window). Only that window: nothing else on the
    /// screen, and never a window of Mochi Squad.
    static func picture(pid: pid_t, around point: CGPoint?) async -> CGImage? {
        guard let content = try? await SCShareableContent.excludingDesktopWindows(true, onScreenWindowsOnly: true) else { return nil }
        let candidates = content.windows.filter { $0.owningApplication?.processID == pid && $0.windowLayer == 0 && $0.frame.width > 80 && $0.frame.height > 60 }
        // Front to back, as the Mac stacks them: the window in front (under the click) is the one the user worked in.
        let order = (CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? [])
            .compactMap { $0[kCGWindowNumber as String] as? CGWindowID }
        let windows = candidates.sorted { (order.firstIndex(of: $0.windowID) ?? .max) < (order.firstIndex(of: $1.windowID) ?? .max) }
        guard let window = windows.first(where: { point.map($0.frame.contains) ?? false }) ?? windows.first else { return nil }
        let configuration = SCStreamConfiguration()
        let scale = min(1, DemoLimits.pixels / max(window.frame.width, window.frame.height)) * 2
        configuration.width = max(1, Int(window.frame.width * scale))
        configuration.height = max(1, Int(window.frame.height * scale))
        configuration.showsCursor = false
        return try? await SCScreenshotManager.captureImage(contentFilter: SCContentFilter(desktopIndependentWindow: window), configuration: configuration)
    }

    /// A step in a few words, in the user's language, for the watching Mochi.
    static func short(_ event: DemoEvent) -> String {
        switch event.kind {
        case .click: return event.label.map { t("Clicked “\($0)”", "„\($0)“ geklickt") } ?? t("Clicked in \(event.app)", "In \(event.app) geklickt")
        case .app: return t("Now in \(event.app)", "Jetzt in \(event.app)")
        case .field: return event.label.map { t("Filled in “\($0)”", "„\($0)“ ausgefüllt") } ?? t("Typed something", "Etwas eingetippt")
        case .file: return t("New file: \(URL(fileURLWithPath: event.path ?? "").lastPathComponent)", "Neue Datei: \(URL(fileURLWithPath: event.path ?? "").lastPathComponent)")
        case .page: return t("Opened a page", "Seite geöffnet")
        case .hidden: return t("Private, not recorded", "Privat, nicht aufgenommen")
        case .result: return t("The result in \(event.app)", "Das Ergebnis in \(event.app)")
        }
    }
}

/// Reads what the screen shows before a picture: secure input, the focused element, every window of the app (a
/// password field anywhere in them, a browser's private-window mark) and the browser's page. Runs off the main thread,
/// within a limit of elements and time; whatever it could not look through counts as unknown, so no picture.
enum DemoScreenCheck {
    static let budget = 2500
    static let seconds = 0.6

    static func context(pid: pid_t, front: String?, target: String?) -> DemoShotContext {
        var context = DemoShotContext()
        context.secureInput = IsSecureEventInputEnabled()
        context.frontApp = front
        context.targetApp = target
        context.browser = target.map { DemoRecorder.browsers.contains($0) } ?? false
        if let focused = DemoRecorder.linked(AXUIElementCreateSystemWide(), kAXFocusedUIElementAttribute) {
            context.focusedSecure = DemoPrivacy.isSecureField(role: DemoRecorder.string(focused, kAXRoleAttribute),
                                                              subrole: DemoRecorder.string(focused, kAXSubroleAttribute),
                                                              label: DemoRecorder.label(of: focused))
        }
        let app = AXUIElementCreateApplication(pid)
        var windows = [AXUIElement]()
        var value: CFTypeRef?
        if AXUIElementCopyAttributeValue(app, kAXWindowsAttribute as CFString, &value) == .success, let list = value as? [AXUIElement] { windows = list }
        if windows.isEmpty, let window = DemoRecorder.linked(app, kAXFocusedWindowAttribute) { windows = [window] }
        context.windows = windows.count
        let found = scan(windows, browser: context.browser)
        context.secureVisible = found.secure
        context.privateMark = found.privateMark
        context.complete = found.complete
        if context.browser { context.url = DemoRecorder.browserURL(pid: pid, bundle: target) }
        return context
    }

    /// Looks through the windows, breadth first: stops at the first password field or private-window mark.
    static func scan(_ windows: [AXUIElement], browser: Bool) -> (secure: Bool, privateMark: Bool, complete: Bool) {
        var queue = windows, index = 0
        let deadline = Date().addingTimeInterval(seconds)
        while index < queue.count {
            guard index < budget, Date() < deadline else { return (false, false, false) }
            let node = queue[index]
            index += 1
            let role = DemoRecorder.string(node, kAXRoleAttribute), subrole = DemoRecorder.string(node, kAXSubroleAttribute)
            if role == "AXSecureTextField" || subrole == "AXSecureTextField" { return (true, false, true) }
            if browser, role != "AXStaticText",
               [kAXTitleAttribute, kAXDescriptionAttribute].contains(where: { DemoPrivacy.isPrivateWindowMark(DemoRecorder.string(node, $0)) }) {
                return (false, true, true)
            }
            var children: CFTypeRef?
            if AXUIElementCopyAttributeValue(node, kAXChildrenAttribute as CFString, &children) == .success, let list = children as? [AXUIElement] {
                queue.append(contentsOf: list)
            }
        }
        return (false, false, true)
    }
}

/// Dictation while showing: the text grows and the latest part is sometimes replaced; for every character the time it
/// was first heard is kept, so each sentence gets the moment it was said.
struct DemoNarrationTrack {
    private(set) var text = ""
    private(set) var times = [Double]()

    mutating func update(_ next: String, at time: Double) {
        let common = zip(text, next).prefix { $0 == $1 }.count
        times = Array(times.prefix(common)) + Array(repeating: time, count: next.count - common)
        text = next
    }

    /// The sentences with the time their first word was heard.
    func sentences() -> [(time: Double, text: String)] {
        var result = [(time: Double, text: String)](), start: Int?, current = ""
        for (index, char) in text.enumerated() {
            if start == nil, !char.isWhitespace { start = index }
            if start != nil { current.append(char) }
            if ".!?".contains(char), let begin = start {
                result.append((times[begin], current.trimmingCharacters(in: .whitespaces)))
                start = nil; current = ""
            }
        }
        if let begin = start, !current.trimmingCharacters(in: .whitespaces).isEmpty { result.append((times[begin], current.trimmingCharacters(in: .whitespaces))) }
        return result
    }
}
