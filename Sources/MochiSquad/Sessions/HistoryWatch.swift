import Foundation
import os

/// Tells at once when a client writes to its history file, so the chat reads the new lines right away instead of at
/// its next look (every one or two seconds). The regular look stays as a fallback: a file that is replaced or not
/// there yet is simply watched again on the next one.
@MainActor final class HistoryWatch {
    private var source: DispatchSourceFileSystemObject?
    private(set) var path: String?
    private var pending = false
    /// Writes come in bursts (one line per block); one read shortly after the first is enough.
    nonisolated static let settle: Duration = .milliseconds(60)

    /// Watches `path` (nil stops watching). `changed` runs on the main actor, at most once per burst.
    func watch(_ path: String?, changed: @escaping @MainActor () -> Void) {
        guard path != self.path || source == nil else { return }
        stop()
        self.path = path
        guard let path else { return }
        let descriptor = open(path, O_EVTONLY)
        guard descriptor >= 0 else { return }
        let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: descriptor, eventMask: [.write, .extend, .delete, .rename], queue: .main)
        source.setEventHandler { [weak self] in
            MainActor.assumeIsolated {
                guard let self else { return }
                let gone = !source.data.isDisjoint(with: [.delete, .rename])
                if gone { self.stop(); self.path = nil }
                guard !self.pending else { return }
                self.pending = true
                Task { @MainActor [weak self] in
                    try? await Task.sleep(for: Self.settle)
                    self?.pending = false
                    changed()
                }
            }
        }
        source.setCancelHandler { close(descriptor) }
        self.source = source
        source.resume()
    }

    func stop() {
        source?.cancel()
        source = nil
        pending = false
    }

    deinit { source?.cancel() }
}

/// How long a message takes from the moment it is sent until the agent's answer shows: written to the debug log only
/// (Console.app, subsystem of the app, category "latency"), never shown, never stored.
@MainActor enum Latency {
    private static let log = Logger(subsystem: "app.mochisquad", category: "latency")
    /// The last message sent to each agent, and which stages were logged for it.
    private static var open = [UUID: (sent: Date, seen: Set<String>)]()

    static func sent(_ agent: UUID, at date: Date = Date()) { open[agent] = (date, []) }

    /// Logs a stage ("handed", "activity", "answer") once per message; returns the seconds since sending, if logged.
    @discardableResult
    static func mark(_ stage: String, _ agent: UUID, at date: Date = Date()) -> TimeInterval? {
        guard var entry = open[agent], !entry.seen.contains(stage) else { return nil }
        entry.seen.insert(stage)
        open[agent] = entry
        let seconds = date.timeIntervalSince(entry.sent)
        log.debug("\(stage, privacy: .public) after \(Int(seconds * 1000), privacy: .public) ms")
        if stage == "answer" { open[agent] = nil }
        return seconds
    }
}
