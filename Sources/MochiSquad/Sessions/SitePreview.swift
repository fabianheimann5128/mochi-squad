import AppKit
import Foundation
import Network
import WebKit

// MARK: - Serving a site on this Mac only

/// Serves one folder read-only on 127.0.0.1, so the user (in their browser) and the app's own renderer can look at a
/// website an agent built. Sandboxed agents still reach no local port; they ask the app through `post preview`.
///
/// Only GET and HEAD; only files whose real path lies inside the folder (links that lead out are refused); no folder
/// listings; requests whose Host is not this loopback address are refused (DNS rebinding).
final class PreviewServer: @unchecked Sendable {
    let root: URL
    private(set) var port: UInt16 = 0
    private var listener: NWListener?
    private let queue = DispatchQueue(label: "dev.mochisquad.preview")
    static let maxFile = 50 * 1024 * 1024
    static let maxHeader = 16 * 1024
    init(root: URL) {
        self.root = root.standardizedFileURL.resolvingSymlinksInPath()
    }

    var address: URL? { port == 0 ? nil : URL(string: "http://127.0.0.1:\(port)/") }
    /// False once the listener stopped or failed; such a server is replaced on the next request.
    var alive: Bool { if case .ready = listener?.state { return true }; return false }

    /// Starts listening on a random port of the loopback interface. Returns once the port is known.
    func start() async throws {
        let parameters = NWParameters.tcp
        parameters.requiredLocalEndpoint = .hostPort(host: .ipv4(.loopback), port: .any)
        parameters.acceptLocalOnly = true
        let listener = try NWListener(using: parameters)
        self.listener = listener
        listener.newConnectionHandler = { [weak self] connection in self?.serve(connection) }
        try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, Error>) in
            let once = Once()
            listener.stateUpdateHandler = { [weak self] state in
                switch state {
                case .ready:
                    guard once.first() else { return }
                    self?.port = listener.port?.rawValue ?? 0
                    done.resume()
                case .failed(let error):
                    guard once.first() else { return }
                    done.resume(throwing: error)
                default: break
                }
            }
            listener.start(queue: queue)
        }
    }

    func stop() { listener?.cancel(); listener = nil }

    private func serve(_ connection: NWConnection) {
        connection.start(queue: queue)
        read(connection, buffer: Data())
    }

    private func read(_ connection: NWConnection, buffer: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 8192) { [weak self] data, _, done, error in
            guard let self else { connection.cancel(); return }
            var buffer = buffer
            if let data { buffer.append(data) }
            if let end = buffer.range(of: Data("\r\n\r\n".utf8)) {
                let head = String(decoding: buffer[..<end.lowerBound], as: UTF8.self)
                self.answer(Self.respond(to: head, root: self.root, port: self.port), on: connection)
            } else if buffer.count > Self.maxHeader || done || error != nil {
                self.answer(Self.status(400, "Bad Request"), on: connection)
            } else {
                self.read(connection, buffer: buffer)
            }
        }
    }

    private func answer(_ response: Data, on connection: NWConnection) {
        connection.send(content: response, completion: .contentProcessed { _ in connection.cancel() })
    }


    /// Method, target and Host of a request head, or nil when it is malformed or not addressed to this server.
    static func request(_ head: String, port: UInt16) -> (method: String, target: String)? {
        let lines = head.components(separatedBy: "\r\n")
        let parts = (lines.first ?? "").split(separator: " ")
        guard parts.count == 3 else { return nil }
        let host = lines.dropFirst().first { $0.lowercased().hasPrefix("host:") }
            .map { $0.dropFirst(5).trimmingCharacters(in: .whitespaces).lowercased() } ?? ""
        guard ["127.0.0.1:\(port)", "localhost:\(port)"].contains(host) else { return nil }
        return (String(parts[0]), String(parts[1]))
    }

    /// The whole response to a request head. Pure, so the rules can be tested without a socket.
    static func respond(to head: String, root: URL, port: UInt16) -> Data {
        let parts = (head.components(separatedBy: "\r\n").first ?? "").split(separator: " ")
        guard parts.count == 3 else { return status(400, "Bad Request") }
        guard let request = request(head, port: port) else { return status(421, "Misdirected Request") }
        guard request.method == "GET" || request.method == "HEAD" else { return status(405, "Method Not Allowed") }
        // Read without following any link, and from the very file that was checked (no swap in between).
        guard let names = components(of: request.target), let found = Confined.read(names, root: root, limit: maxFile) else { return status(404, "Not Found") }
        return ok(found.data, type: contentType(of: URL(fileURLWithPath: found.name)), head: request.method == "HEAD")
    }

    /// The path components a request names, decoded; nil for anything with hidden names or parent references.
    static func components(of target: String) -> [String]? {
        let path = String(target.split(separator: "?", maxSplits: 1).first ?? "").split(separator: "#", maxSplits: 1).first.map(String.init) ?? ""
        guard path.hasPrefix("/"), let decoded = path.removingPercentEncoding, !decoded.contains("\0") else { return nil }
        let parts = decoded.split(separator: "/").map(String.init)
        return parts.allSatisfy(Confined.plain) ? parts : nil
    }

    /// Pages a squad wrote may talk only to this server: no requests, frames, images or fonts from anywhere else
    /// (other local services included), in the user's browser and in the renderer alike.
    static let policy = "default-src 'self' data: blob:; script-src 'self' 'unsafe-inline' 'unsafe-eval' blob:; style-src 'self' 'unsafe-inline'; "
        + "img-src 'self' data: blob:; media-src 'self' data: blob:; font-src 'self' data:; connect-src 'self'; frame-src 'self'; "
        + "worker-src 'self' blob:; form-action 'self'; base-uri 'self'; object-src 'none'"

    static func ok(_ data: Data, type: String, head: Bool) -> Data {
        var header = "HTTP/1.1 200 OK\r\nContent-Type: \(type)\r\nContent-Length: \(data.count)\r\n"
        if type.hasPrefix("text/html") || type.hasPrefix("image/svg") { header += "Content-Security-Policy: \(policy)\r\nReferrer-Policy: no-referrer\r\n" }
        header += "Cache-Control: no-store\r\nX-Content-Type-Options: nosniff\r\nConnection: close\r\n\r\n"
        return Data(header.utf8) + (head ? Data() : data)
    }

    /// The file a request path names: inside the folder after resolving links, a regular file, not too large.
    /// A folder means its index.html. Hidden files and folders are never served.
    static func file(for target: String, root: URL) -> URL? {
        let path = String(target.split(separator: "?", maxSplits: 1).first ?? "").split(separator: "#", maxSplits: 1).first.map(String.init) ?? ""
        guard path.hasPrefix("/"), let decoded = path.removingPercentEncoding, !decoded.contains("\0") else { return nil }
        let parts = decoded.split(separator: "/").map(String.init)
        guard !parts.contains(where: { $0 == ".." || $0.hasPrefix(".") }) else { return nil }
        var file = parts.reduce(root) { $0.appendingPathComponent($1) }
        var isFolder: ObjCBool = false
        if FileManager.default.fileExists(atPath: file.path, isDirectory: &isFolder), isFolder.boolValue {
            file = file.appendingPathComponent("index.html")
        }
        let real = file.standardizedFileURL.resolvingSymlinksInPath()
        guard real.path.hasPrefix(root.path + "/"),
              let values = try? real.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]),
              values.isRegularFile == true, (values.fileSize ?? 0) <= maxFile else { return nil }
        return real
    }

    static func status(_ code: Int, _ text: String) -> Data {
        Data("HTTP/1.1 \(code) \(text)\r\nContent-Length: 0\r\nConnection: close\r\n\r\n".utf8)
    }

    static func contentType(of file: URL) -> String {
        switch file.pathExtension.lowercased() {
        case "html", "htm": return "text/html; charset=utf-8"
        case "css": return "text/css; charset=utf-8"
        case "js", "mjs": return "text/javascript; charset=utf-8"
        case "json", "map": return "application/json"
        case "svg": return "image/svg+xml"
        case "png": return "image/png"
        case "jpg", "jpeg": return "image/jpeg"
        case "webp": return "image/webp"
        case "avif": return "image/avif"
        case "gif": return "image/gif"
        case "ico": return "image/x-icon"
        case "woff2": return "font/woff2"
        case "woff": return "font/woff"
        case "ttf": return "font/ttf"
        case "otf": return "font/otf"
        case "mp4": return "video/mp4"
        case "webm": return "video/webm"
        case "glb": return "model/gltf-binary"
        case "gltf": return "model/gltf+json"
        case "txt", "md": return "text/plain; charset=utf-8"
        case "xml": return "application/xml"
        case "wasm": return "application/wasm"
        default: return "application/octet-stream"
        }
    }
}

/// True the first time only; the listener's state handler runs on its queue.
private final class Once: @unchecked Sendable {
    private let lock = NSLock()
    private var done = false
    func first() -> Bool { lock.lock(); defer { lock.unlock() }; if done { return false }; done = true; return true }
}

// MARK: - Looking at a site

/// What `post preview <folder>` does: serves the site, renders it off screen at phone, tablet and desktop width,
/// scrolls through it, and writes screenshots and a check report into the squad's folder for the critic.
@MainActor final class SitePreview {
    static let shared = SitePreview()
    private var servers = [String: PreviewServer]()
    /// Folders in the order their servers started: the oldest one stops when more than `maxServers` run.
    private var started = [String]()
    private var starting = [String: Task<Result<PreviewServer, PreviewFailure>, Never>]()
    /// One render at a time: a squad cannot pile up off-screen browsers.
    private var rendering = false
    static let maxServers = 6
    static let widths: [(width: CGFloat, height: CGFloat, name: String)] = [(390, 844, "phone"), (768, 1024, "tablet"), (1440, 900, "desktop")]
    static let maxFrames = 10

    /// The site folder an agent named, if it is a folder with an index.html inside the project (links resolved).
    nonisolated static func siteFolder(_ named: String, project: URL) -> URL? {
        let text = named.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !text.contains("\0") else { return nil }
        let base = project.standardizedFileURL.resolvingSymlinksInPath()
        let folder = (text.hasPrefix("/") ? URL(fileURLWithPath: text) : base.appendingPathComponent(text)).standardizedFileURL.resolvingSymlinksInPath()
        guard folder.path == base.path || folder.path.hasPrefix(base.path + "/") else { return nil }
        let index = folder.appendingPathComponent("index.html").resolvingSymlinksInPath()
        guard index.path.hasPrefix(folder.path + "/"), FileManager.default.isReadableFile(atPath: index.path) else { return nil }
        return folder
    }

    /// The server of a site folder, started on first use and kept while the app runs.
    private func server(for folder: URL, project: URL) async -> Result<PreviewServer, PreviewFailure> {
        let key = folder.path
        if let running = servers[key], running.address != nil, running.alive { return .success(running) }
        // Two requests at the same moment wait for the same start instead of starting two servers.
        if let pending = starting[key] { return await pending.value }
        let task = Task { @MainActor () -> Result<PreviewServer, PreviewFailure> in
            servers[key]?.stop()
            let server = PreviewServer(root: folder)
            do { try await server.start() } catch { return .failure(PreviewFailure(text: "the local preview server could not start (\(error.localizedDescription))")) }
            servers[key] = server
            started.removeAll { $0 == key }
            started.append(key)
            while started.count > Self.maxServers { let oldest = started.removeFirst(); servers.removeValue(forKey: oldest)?.stop() }
            return .success(server)
        }
        starting[key] = task
        let result = await task.value
        starting[key] = nil
        return result
    }

    struct PreviewFailure: Error { let text: String }

    /// The receipt for the agent: where the screenshots and the report are, and the address for the user.
    func run(_ named: String, project: URL) async -> String {
        guard let folder = Self.siteFolder(named, project: project) else {
            return "No preview: \"\(named)\" is not a folder with an index.html inside the project folder. Give the site folder, e.g. `post preview site`."
        }
        let server: PreviewServer
        switch await self.server(for: folder, project: project) {
        case .failure(let failure): return "No preview: \(failure.text)."
        case .success(let running): server = running
        }
        guard let address = server.address else { return "No preview: the local preview server has no address." }
        guard !rendering else { return "No preview yet: another preview is being rendered. Try again in a minute." }
        rendering = true
        defer { rendering = false }
        let stamp = Self.stampFormatter.string(from: Date())
        // Made without following links, inside the squad: a link planted in .mochi-squad cannot redirect the writes.
        guard let out = Confined.makeFolder([".mochi-squad", "previews", stamp], in: project.standardizedFileURL.resolvingSymlinksInPath()) else {
            return "No preview: the folder for the screenshots could not be created (read-only project, or a link in .mochi-squad)."
        }
        let relative = out.names.joined(separator: "/")
        var report = PreviewReport(address: address.absoluteString, folder: folder.path)
        for size in Self.widths {
            let plain = address
            let shot = await Shooter.shoot(plain, width: size.width, height: size.height, name: size.name, into: out, prefix: relative,
                                           runAxe: size.name == "desktop")
            report.views.append(shot)
        }
        let plain = address
        report.motion = await Shooter.motion(plain, into: out, prefix: relative)
        out.write("report.md", Data(report.markdown(relativeTo: project).utf8))
        if let json = try? JSONEncoder().encode(report) { out.write("report.json", json) }
        return """
        Preview ready.
        Address for the user (opens in their browser on this Mac): \(address.absoluteString)
        Screenshots and report: \(relative)/ (read report.md first; one overview image per width: \(Self.widths.map { "\(relative)/\($0.name)-overview.png" }.joined(separator: ", "))\(report.motion.isEmpty ? "" : "; motion: " + report.motion.joined(separator: ", ")))
        \(report.summary)
        """
    }

    private static let stampFormatter: DateFormatter = {
        let format = DateFormatter()
        format.dateFormat = "yyyyMMdd-HHmmss"
        format.locale = Locale(identifier: "en_US_POSIX")
        return format
    }()
}

/// What the renderer found, per width.
struct PreviewReport: Codable {
    struct View: Codable {
        var name: String
        var width: Int
        var pageHeight: Int = 0
        var frames: [String] = []
        var overview: String?
        var findings: [String] = []
        var errors: [String] = []
        var failed: [String] = []
        var meta: [String: String] = [:]
        var axe: [String] = []
        var timedOut = false
    }
    var address: String
    var folder: String
    var views: [View] = []
    /// Contact sheets of the page in motion (desktop): the first seconds after loading, then a slow scroll.
    var motion: [String] = []

    var problemCount: Int { views.reduce(0) { $0 + $1.findings.count + $1.errors.count + $1.failed.count + $1.axe.count } }

    var summary: String {
        let lines = views.map { view -> String in
            let parts = ["\(view.findings.count) layout", "\(view.errors.count) script errors", "\(view.failed.count) failed files"]
                + (view.axe.isEmpty ? [] : ["\(view.axe.count) accessibility"])
            return "- \(view.name) \(view.width)px: " + parts.joined(separator: ", ") + (view.timedOut ? " (timed out)" : "")
        }
        return "Automatic checks (\(problemCount) findings):\n" + lines.joined(separator: "\n")
    }

    func markdown(relativeTo project: URL) -> String {
        var text = "# Preview report\n\nAddress: \(address)\n\nThe screenshots show the page in WebKit (Safari's engine) at each width, scrolled from top to bottom. "
            + "Look at every frame yourself; these checks only catch what a script can see.\n"
        for view in views {
            text += "\n## \(view.name) · \(view.width) px · page height \(view.pageHeight) px\(view.timedOut ? " · TIMED OUT" : "")\n\n"
            if let overview = view.overview { text += "Overview: `\(overview)`\n\n" }
            text += "Frames: " + view.frames.map { "`\($0)`" }.joined(separator: ", ") + "\n\n"
            if !view.meta.isEmpty { text += "Page: " + view.meta.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: " · ") + "\n\n" }
            for (title, items) in [("Layout", view.findings), ("Script errors", view.errors), ("Files that failed to load", view.failed), ("Accessibility (axe-core)", view.axe)] where !items.isEmpty {
                text += "### \(title)\n" + items.map { "- " + $0 }.joined(separator: "\n") + "\n\n"
            }
        }
        if !motion.isEmpty {
            text += "\n## Motion · desktop\n\nEach sheet is 12 frames in time order (left to right, top to bottom): the first sheet the seconds after "
                + "loading, then a slow scroll in small steps. Judge intro, reveals, hand-overs between sections and the ending here.\n\n"
                + motion.map { "`\($0)`" }.joined(separator: ", ") + "\n"
        }
        return text
    }
}

// MARK: - The off-screen renderer

@MainActor private final class Shooter: NSObject, WKNavigationDelegate {
    private let view: WKWebView
    private let window: NSWindow
    private var loaded: CheckedContinuation<Bool, Never>?
    private let origin: URL

    /// Everything is blocked but the preview's own address: no other local service, no network, no other squad's
    /// preview. The page is the squad's own work and must not need anything else (fonts and libraries are local).
    static func rules(port: Int) -> String {
        #"[{"trigger":{"url-filter":".*"},"action":{"type":"block"}},"#
            + #"{"trigger":{"url-filter":"^http://127\\.0\\.0\\.1:\#(port)/"},"action":{"type":"ignore-previous-rules"}}]"#
    }

    private init(origin: URL, width: CGFloat, height: CGFloat, rules: WKContentRuleList) {
        self.origin = origin
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        configuration.userContentController.add(rules)
        configuration.userContentController.addUserScript(WKUserScript(source: Shooter.watch, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        if let axe = Shooter.axeSource {
            configuration.userContentController.addUserScript(WKUserScript(source: axe, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        }
        view = WKWebView(frame: CGRect(x: 0, y: 0, width: width, height: height), configuration: configuration)
        // Far off every screen, never key, never in the window list: the user does not see it.
        window = NSWindow(contentRect: CGRect(x: -30000, y: -30000, width: width, height: height), styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.ignoresMouseEvents = true
        window.collectionBehavior = [.transient, .ignoresCycle, .stationary]
        window.contentView = view
        super.init()
        view.navigationDelegate = self
    }

    /// Only the preview's own address; everything else (a link, a redirect elsewhere) is not followed.
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy) -> Void) {
        guard let url = action.request.url else { decisionHandler(.cancel); return }
        let own = url.scheme == "http" && url.host == origin.host && url.port == origin.port
        decisionHandler(own || url.absoluteString == "about:blank" ? .allow : .cancel)
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { loaded?.resume(returning: true); loaded = nil }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { loaded?.resume(returning: false); loaded = nil }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { loaded?.resume(returning: false); loaded = nil }

    static let timeLimit: Double = 60

    static func shoot(_ address: URL, width: CGFloat, height: CGFloat, name: String, into out: Confined.Folder, prefix: String, runAxe: Bool) async -> PreviewReport.View {
        var failed = PreviewReport.View(name: name, width: Int(width))
        failed.timedOut = true
        // Fails closed: without the block list nothing is rendered.
        guard let port = address.port, let rules = await withCheckedContinuation({ (done: CheckedContinuation<WKContentRuleList?, Never>) in
            WKContentRuleListStore.default().compileContentRuleList(forIdentifier: "mochi-preview-\(port)", encodedContentRuleList: rules(port: port)) { list, _ in done.resume(returning: list) }
        }) else { failed.findings.append("The preview could not be rendered safely (block list unavailable)."); return failed }
        let shooter = Shooter(origin: address, width: width, height: height, rules: rules)
        defer { shooter.window.close() }
        // A page that never settles still gets an answer: the whole width has one minute.
        return await withTaskGroup(of: PreviewReport.View?.self) { group in
            group.addTask { @MainActor in await shooter.run(address, width: width, height: height, name: name, into: out, prefix: prefix, runAxe: runAxe) }
            group.addTask { try? await Task.sleep(for: .seconds(timeLimit)); return nil }
            let first = await group.next() ?? nil
            group.cancelAll()
            if let first { return first }
            failed.findings.append("Rendering took longer than \(Int(timeLimit)) seconds and was stopped.")
            return failed
        }
    }

    /// The page in motion at desktop size: 12 frames in the seconds after loading, then a slow scroll in steps of a sixth
    /// of the screen, as contact sheets of 12 small frames each (motion-01.png …). At most two minutes.
    static func motion(_ address: URL, into out: Confined.Folder, prefix: String) async -> [String] {
        guard let port = address.port, let rules = await withCheckedContinuation({ (done: CheckedContinuation<WKContentRuleList?, Never>) in
            WKContentRuleListStore.default().compileContentRuleList(forIdentifier: "mochi-preview-\(port)", encodedContentRuleList: rules(port: port)) { list, _ in done.resume(returning: list) }
        }) else { return [] }
        let shooter = Shooter(origin: address, width: 1440, height: 900, rules: rules)
        defer { shooter.window.close() }
        return await withTaskGroup(of: [String]?.self) { group in
            group.addTask { @MainActor in await shooter.film(address, into: out, prefix: prefix) }
            group.addTask { try? await Task.sleep(for: .seconds(120)); return nil }
            let first = await group.next() ?? nil
            group.cancelAll()
            return first ?? []
        }
    }

    private func film(_ address: URL, into out: Confined.Folder, prefix: String) async -> [String] {
        window.orderFrontRegardless()
        window.alphaValue = 0.01
        let ok = await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in
            loaded = done
            view.load(URLRequest(url: address, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20))
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(25))
                if let pending = self?.loaded { self?.loaded = nil; pending.resume(returning: false) }
            }
        }
        guard ok else { return [] }
        let config = WKSnapshotConfiguration()
        config.snapshotWidth = 480
        var frames = [NSImage]()
        for _ in 0..<12 {
            if let image = try? await view.takeSnapshot(configuration: config) { frames.append(image) }
            try? await Task.sleep(for: .milliseconds(450))
        }
        let pageHeight = (try? await view.evaluateJavaScript("Math.max(document.documentElement.scrollHeight, document.body ? document.body.scrollHeight : 0)") as? Double) ?? 900
        var y = 0.0
        while y < pageHeight - 900, frames.count < 12 * 8, !Task.isCancelled {
            y = min(pageHeight - 900, y + 150)
            _ = try? await view.callAsyncJavaScript("window.scrollTo(0, \(y)); await new Promise(r => setTimeout(r, 380)); return 1", contentWorld: .page)
            if let image = try? await view.takeSnapshot(configuration: config) { frames.append(image) }
        }
        var sheets = [String]()
        for (index, start) in stride(from: 0, to: frames.count, by: 12).enumerated() {
            let part = Array(frames[start..<min(frames.count, start + 12)])
            guard let first = part.first else { continue }
            let w = first.size.width, h = first.size.height, gap: CGFloat = 4
            let sheet = NSImage(size: CGSize(width: w * 4 + gap * 3, height: h * 3 + gap * 2))
            sheet.lockFocus()
            NSColor.black.setFill(); CGRect(origin: .zero, size: sheet.size).fill()
            for (i, image) in part.enumerated() {
                let x = CGFloat(i % 4) * (w + gap), row = CGFloat(i / 4)
                image.draw(in: CGRect(x: x, y: sheet.size.height - (row + 1) * h - row * gap, width: w, height: h))
            }
            sheet.unlockFocus()
            let file = "motion-\(String(format: "%02d", index + 1)).png"
            if let png = Self.png(sheet), out.write(file, png) { sheets.append(prefix + "/" + file) }
        }
        return sheets
    }

    private func run(_ address: URL, width: CGFloat, height: CGFloat, name: String, into out: Confined.Folder, prefix: String, runAxe: Bool) async -> PreviewReport.View {
        var result = PreviewReport.View(name: name, width: Int(width))
        window.orderFrontRegardless()
        window.alphaValue = 0.01
        let ok = await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in
            loaded = done
            view.load(URLRequest(url: address, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20))
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(25))
                if let pending = self?.loaded { self?.loaded = nil; pending.resume(returning: false) }
            }
        }
        if !ok { result.timedOut = true; result.findings.append("The page did not finish loading within 25 seconds.") }
        // Fonts, intro animations and lazy content get a moment, as a visitor would give them.
        _ = try? await view.callAsyncJavaScript("await document.fonts.ready; await new Promise(r => setTimeout(r, 1500)); return 1", contentWorld: .page)
        let pageHeight = (try? await view.evaluateJavaScript("Math.max(document.documentElement.scrollHeight, document.body ? document.body.scrollHeight : 0)") as? Double) ?? Double(height)
        result.pageHeight = Int(pageHeight)
        let step = height * 0.9
        let count = min(SitePreview.maxFrames, max(1, Int(ceil((pageHeight - height) / step)) + 1))
        var images = [NSImage]()
        for index in 0..<count {
            let y = index == count - 1 ? max(0, pageHeight - height) : Double(index) * step
            _ = try? await view.callAsyncJavaScript("window.scrollTo(0, \(y)); await new Promise(r => setTimeout(r, 900)); return 1", contentWorld: .page)
            let config = WKSnapshotConfiguration()
            config.snapshotWidth = NSNumber(value: Double(width))
            guard let image = try? await view.takeSnapshot(configuration: config) else { continue }
            let file = "\(name)-\(String(format: "%02d", index + 1)).png"
            if Task.isCancelled { break }
            if let png = Self.png(image), out.write(file, png) {
                result.frames.append(prefix + "/" + file)
                images.append(image)
            }
        }
        if let sheet = Self.overview(images, width: width), let png = Self.png(sheet), out.write("\(name)-overview.png", png) {
            result.overview = prefix + "/\(name)-overview.png"
        }
        _ = try? await view.callAsyncJavaScript("window.scrollTo(0, 0); await new Promise(r => setTimeout(r, 400)); return 1", contentWorld: .page)
        if let audit = try? await view.callAsyncJavaScript(Self.audit, arguments: ["phone": width < 500], contentWorld: .page) as? [String: Any] {
            result.findings += (audit["findings"] as? [String]) ?? []
            result.errors = (audit["errors"] as? [String]) ?? []
            result.failed = (audit["failed"] as? [String]) ?? []
            result.meta = (audit["meta"] as? [String: String]) ?? [:]
        }
        if runAxe, Self.axeSource != nil,
           let axe = try? await view.callAsyncJavaScript(Self.axeRun, contentWorld: .page) as? [String] {
            result.axe = axe
        }
        return result
    }

    /// Saved at one pixel per point: Retina doubles every side, which only makes the files heavier for the critic.
    private static func png(_ image: NSImage) -> Data? {
        let width = Int(image.size.width.rounded()), height = Int(image.size.height.rounded())
        guard width > 0, height > 0, let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8,
                                                         samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                                         bytesPerRow: 0, bitsPerPixel: 0) else { return nil }
        rep.size = image.size
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        image.draw(in: CGRect(origin: .zero, size: image.size))
        NSGraphicsContext.restoreGraphicsState()
        return rep.representation(using: .png, properties: [:])
    }

    /// The frames one under the other at half size: the whole page at a glance.
    private static func overview(_ images: [NSImage], width: CGFloat) -> NSImage? {
        guard !images.isEmpty else { return nil }
        let scale: CGFloat = width > 800 ? 0.4 : 0.8
        let w = width * scale
        let heights = images.map { $0.size.height * (w / max($0.size.width, 1)) }
        let total = min(heights.reduce(0, +), 16_000)
        let sheet = NSImage(size: CGSize(width: w, height: total))
        sheet.lockFocus()
        var y = total
        for (image, h) in zip(images, heights) {
            y -= h
            image.draw(in: CGRect(x: 0, y: y, width: w, height: h))
            NSColor.systemRed.withAlphaComponent(0.5).setFill()
            CGRect(x: 0, y: y, width: w, height: 1).fill()
        }
        sheet.unlockFocus()
        return sheet
    }

    /// axe-core, shipped with the app (MPL-2.0, see NOTICE). Without it the accessibility part is left out.
    static let axeSource: String? = Bundle.main.url(forResource: "axe.min", withExtension: "js").flatMap { try? String(contentsOf: $0, encoding: .utf8) }

    /// Notes script errors and files that failed to load, from the first line of the page on.
    static let watch = """
    (() => {
      const m = window.__mochi = { errors: [], failed: [] };
      const cut = s => String(s).slice(0, 300);
      addEventListener('error', e => {
        const t = e.target;
        if (t && t !== window && (t.src || t.href)) m.failed.length < 30 && m.failed.push(cut(t.src || t.href));
        else m.errors.length < 30 && m.errors.push(cut((e.message || 'Error') + (e.filename ? ' at ' + e.filename + ':' + e.lineno : '')));
      }, true);
      addEventListener('unhandledrejection', e => m.errors.length < 30 && m.errors.push(cut('Unhandled promise: ' + (e.reason && e.reason.message || e.reason))));
      const original = console.error;
      console.error = function (...a) { m.errors.length < 30 && m.errors.push(cut(a.map(String).join(' '))); return original.apply(this, a); };
    })();
    """

    /// What a script can judge: overflow, overlapping text, small tap targets and text, images, page basics.
    static let audit = """
    const out = [], meta = {};
    const W = innerWidth, doc = document.documentElement;
    const visible = el => { const s = getComputedStyle(el); if (s.visibility === 'hidden' || s.display === 'none' || +s.opacity === 0) return false;
      const r = el.getBoundingClientRect(); return r.width > 1 && r.height > 1; };
    const label = el => { let s = el.tagName.toLowerCase(); if (el.id) s += '#' + el.id; else if (el.classList.length) s += '.' + [...el.classList].slice(0, 2).join('.');
      const t = (el.innerText || el.alt || el.getAttribute('aria-label') || '').trim().replace(/\\s+/g, ' ').slice(0, 40); return t ? s + ' "' + t + '"' : s; };
    if (doc.scrollWidth > W + 1) {
      const wide = [...document.body.querySelectorAll('*')].filter(el => { const r = el.getBoundingClientRect(); return r.right > W + 1 && visible(el); }).slice(0, 5);
      out.push('Horizontal scroll: the page is ' + doc.scrollWidth + ' px wide at ' + W + ' px. Too wide: ' + wide.map(label).join(', '));
    }
    const texts = [...document.body.querySelectorAll('h1,h2,h3,h4,h5,h6,p,li,a,button,span,label,figcaption,blockquote,small,strong,em,td,th,dt,dd')]
      .filter(el => visible(el) && [...el.childNodes].some(n => n.nodeType === 3 && n.textContent.trim().length > 1));
    const boxes = texts.slice(0, 500).map(el => ({ el, r: el.getBoundingClientRect(), y: el.getBoundingClientRect().top + scrollY }));
    let overlaps = 0;
    for (let i = 0; i < boxes.length && overlaps < 8; i++) for (let j = i + 1; j < boxes.length && overlaps < 8; j++) {
      const a = boxes[i], b = boxes[j];
      if (a.el.contains(b.el) || b.el.contains(a.el)) continue;
      const x = Math.min(a.r.right, b.r.right) - Math.max(a.r.left, b.r.left);
      const y = Math.min(a.y + a.r.height, b.y + b.r.height) - Math.max(a.y, b.y);
      if (x > 4 && y > 4 && x * y > 0.15 * Math.min(a.r.width * a.r.height, b.r.width * b.r.height)) {
        overlaps++; out.push('Text overlaps text: ' + label(a.el) + ' and ' + label(b.el) + ' (at ' + Math.round(Math.max(a.y, b.y)) + ' px from the top)');
      }
    }
    if (phone) {
      const small = [...document.querySelectorAll('a,button,input,select,textarea,[role=button]')].filter(el => {
        if (!visible(el)) return false; const r = el.getBoundingClientRect(); return (r.width < 44 || r.height < 44) && !(el.tagName === 'A' && el.closest('p,li'));
      });
      if (small.length) out.push(small.length + ' tap targets smaller than 44 px: ' + small.slice(0, 6).map(label).join(', '));
      const tiny = texts.filter(el => parseFloat(getComputedStyle(el).fontSize) < 14);
      if (tiny.length) out.push(tiny.length + ' texts under 14 px on the phone: ' + tiny.slice(0, 5).map(label).join(', '));
      const body = parseFloat(getComputedStyle(document.querySelector('p') || document.body).fontSize);
      if (body < 16) out.push('Body text is ' + body + ' px on the phone (16 px or more reads well).');
    }
    const imgs = [...document.images];
    const broken = imgs.filter(i => i.complete && i.naturalWidth === 0 && i.getAttribute('src'));
    if (broken.length) out.push(broken.length + ' images do not load: ' + broken.slice(0, 5).map(i => i.getAttribute('src')).join(', '));
    const noAlt = imgs.filter(i => !i.hasAttribute('alt'));
    if (noAlt.length) out.push(noAlt.length + ' images without alt text: ' + noAlt.slice(0, 5).map(i => i.getAttribute('src')).join(', '));
    const heavy = imgs.filter(i => { const r = i.getBoundingClientRect(); return r.width > 0 && i.naturalWidth > 2.5 * r.width * devicePixelRatio && i.naturalWidth > 1200; });
    if (heavy.length) out.push(heavy.length + ' images far larger than shown (slow on phones): ' + heavy.slice(0, 5).map(i => i.getAttribute('src') + ' ' + i.naturalWidth + 'px').join(', '));
    meta.title = document.title || '(none)';
    meta.description = (document.querySelector('meta[name=description]') || {}).content ? 'yes' : 'MISSING';
    meta.h1 = String(document.querySelectorAll('h1').length);
    meta.lang = doc.lang || 'MISSING';
    meta.viewport = document.querySelector('meta[name=viewport]') ? 'yes' : 'MISSING';
    meta.ogImage = document.querySelector('meta[property="og:image"]') ? 'yes' : 'missing';
    meta.reducedMotion = [...document.styleSheets].some(s => { try { return [...s.cssRules].some(r => r.media && /prefers-reduced-motion/.test(r.media.mediaText)); } catch (e) { return false; } })
      || /prefers-reduced-motion/.test(document.documentElement.innerHTML) ? 'handled' : 'NOT HANDLED';
    if (meta.description === 'MISSING') out.push('No meta description.');
    if (meta.h1 !== '1') out.push('The page has ' + meta.h1 + ' h1 headings (exactly one is right).');
    if (meta.lang === 'MISSING') out.push('No lang attribute on <html>.');
    if (meta.viewport === 'MISSING') out.push('No viewport meta tag: phones will show a zoomed-out desktop page.');
    if (meta.reducedMotion !== 'handled') out.push('prefers-reduced-motion is not handled anywhere.');
    return { findings: out, errors: (window.__mochi || {}).errors || [], failed: (window.__mochi || {}).failed || [], meta };
    """

    /// The serious and critical WCAG A/AA findings of axe-core, one line each.
    static let axeRun = """
    if (!window.axe) return [];
    const r = await axe.run(document, { runOnly: { type: 'tag', values: ['wcag2a', 'wcag2aa', 'wcag21aa'] }, resultTypes: ['violations'] });
    return r.violations.filter(v => v.impact === 'serious' || v.impact === 'critical')
      .map(v => v.impact + ' · ' + v.id + ' · ' + v.help + ' · ' + v.nodes.length + 'x · e.g. ' + (v.nodes[0] ? v.nodes[0].target.join(' ') : '')).slice(0, 25);
    """
}
