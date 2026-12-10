import Foundation

enum PythonToolError: LocalizedError {
    case missingScript(String)
    case failed(String)
    var errorDescription: String? {
        switch self {
        // No "helper" here: that word means Mochi's helpers. The file name stays in brackets for a bug report.
        case .missingScript(let name): return t("Part of Mochi Squad is missing (\(name)). Please install Mochi Squad again.",
                                                "Ein Teil von Mochi Squad fehlt (\(name)). Installiere Mochi Squad bitte neu.")
        case .failed(let name): return t("Part of Mochi Squad stopped with an error (\(name)). Try again; if it keeps happening, install Mochi Squad again.",
                                         "Ein Teil von Mochi Squad ist mit einem Fehler stehen geblieben (\(name)). Versuch es noch einmal; passiert es wieder, installiere Mochi Squad neu.")
        }
    }
}

/// Starts a Python helper from the app bundle and reads its JSON output.
/// Reading happens on its own queue so that no Swift Concurrency thread blocks; cancelling ends the process.
enum PythonTool {
    private static let queue = DispatchQueue(label: "mochi.python-tool", qos: .utility, attributes: .concurrent)

    static func run<T: Decodable>(_ script: String, _ args: [String], as type: T.Type) async throws -> T {
        try JSONDecoder().decode(type, from: try await output(script, args))
    }

    /// How many helper processes were started (for the benchmarks: idle polling shows here).
    nonisolated(unsafe) static var calls = 0

    static func output(_ script: String, _ args: [String]) async throws -> Data {
        // History reads of an open chat go to the helper that stays running: no new Python per read.
        // The chat list (a database query) stays a single run, so it never holds up a read.
        if script == "history", args.first != "list", let answer = await HelperServer.history.request(args) { return answer }
        calls += 1
        guard let tool = AppPaths.script(script) else { throw PythonToolError.missingScript(script) }
        let process = Process()
        process.executableURL = AppPaths.python
        process.arguments = ["-B", tool.path] + args
        process.environment = AppPaths.helperEnvironment()
        let output = Pipe()
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        process.standardInput = FileHandle.nullDevice
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Data, Error>) in
                queue.async {
                    do { try process.run() } catch { continuation.resume(throwing: error); return }
                    let data = output.fileHandleForReading.readDataToEndOfFile()
                    process.waitUntilExit()
                    if process.terminationStatus == 0 { continuation.resume(returning: data) }
                    else { continuation.resume(throwing: PythonToolError.failed(script)) }
                }
            }
        } onCancel: {
            if process.isRunning { process.terminate() }
        }
    }
}


/// A Python helper that stays running and answers one command per line (history.py serve). Starting Python for
/// each read of an open chat cost about 100 ms; a request to the running helper takes a few. Requests go one after
/// the other on its own queue. If the helper cannot start, hangs or answers wrongly it is ended, and the caller
/// falls back to a single run (nil).
final class HelperServer: @unchecked Sendable {
    static let history = HelperServer(script: "history")
    /// Longest wait for one answer before the helper is ended.
    static let timeout: TimeInterval = 20

    private let script: String
    private let queue = DispatchQueue(label: "mochi.helper-server", qos: .userInitiated)
    private var process: Process?
    private var input: FileHandle?
    private var output: FileHandle?
    private var buffer = Data()
    private var language: String?
    /// The helper file the running process was started from.
    private var running: URL?
    private var failures = 0
    /// How many helpers were started (for the benchmarks).
    private(set) var starts = 0

    init(script: String) { self.script = script }

    func request(_ args: [String]) async -> Data? {
        // The helper's file is looked up here, in the caller's task (a test's own scripts folder is task-local).
        let tool = AppPaths.script(script)
        return await withCheckedContinuation { continuation in
            queue.async { continuation.resume(returning: self.answer(args, tool: tool)) }
        }
    }

    /// On the queue: one request and its answer line.
    private func answer(_ args: [String], tool: URL?) -> Data? {
        // After repeated trouble the single runs take over for good.
        guard failures < 3 else { return nil }
        let environment = AppPaths.helperEnvironment()
        if process?.isRunning != true || language != environment["MOCHI_LANG"] || running != tool {
            stop(); guard start(environment, tool: tool) else { failures += 1; return nil }
        }
        guard let input, let line = try? JSONSerialization.data(withJSONObject: ["args": args]) else { return nil }
        let watchdog = DispatchWorkItem { [weak process] in process?.terminate() }
        DispatchQueue.global().asyncAfter(deadline: .now() + Self.timeout, execute: watchdog)
        defer { watchdog.cancel() }
        do { try input.write(contentsOf: line + Data([10])) } catch { stop(); failures += 1; return nil }
        guard let reply = readLine() else { stop(); failures += 1; return nil }
        if reply.starts(with: Data("OK ".utf8)) { return reply.dropFirst(3) }
        // "ERR …": the command failed (as a single run would), the helper itself is fine.
        return Data("null".utf8)
    }

    private func start(_ environment: [String: String], tool: URL?) -> Bool {
        guard let tool else { return false }
        // A helper that ended must not take the app down through a write to its pipe (the app sets this at launch too).
        signal(SIGPIPE, SIG_IGN)
        let process = Process()
        process.executableURL = AppPaths.python
        process.arguments = ["-B", tool.path, "serve"]
        process.environment = environment
        let stdin = Pipe(), stdout = Pipe()
        process.standardInput = stdin
        process.standardOutput = stdout
        process.standardError = FileHandle.nullDevice
        do { try process.run() } catch { return false }
        self.process = process
        input = stdin.fileHandleForWriting
        output = stdout.fileHandleForReading
        buffer = Data()
        language = environment["MOCHI_LANG"]
        running = tool
        starts += 1
        return true
    }

    private func readLine() -> Data? {
        while true {
            if let end = buffer.firstIndex(of: 10) {
                let line = buffer[buffer.startIndex..<end]
                buffer = Data(buffer[buffer.index(after: end)...])
                return Data(line)
            }
            guard let chunk = output?.availableData, !chunk.isEmpty else { return nil }
            buffer.append(chunk)
            // An answer is a page of a history, never this large: something is wrong.
            if buffer.count > 64 * 1024 * 1024 { return nil }
        }
    }

    private func stop() {
        if process?.isRunning == true { process?.terminate() }
        try? input?.close()
        process = nil; input = nil; output = nil; buffer = Data()
    }

    deinit { stop() }
}
