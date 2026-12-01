import Foundation
import os

/// Tells at once when a client writes to its history file, so the chat reads the new lines right away instead of at
/// its next look (every one or two seconds). The regular look stays as a fallback: a file that is replaced or not
/// there yet is simply watched again on the next one.
@MainActor final class HistoryWatch {
    private var source: DispatchSourceFileSystemObject?
    private(set) var path: String?
    private var pending: Task<Void, Never>?
    /// Counts every start and stop: a read scheduled for an earlier file (another chat) never runs after a switch.
    private(set) var generation = 0
    /// Writes come in bursts (one line per block); one read shortly after the first is enough.
    nonisolated static let settle: Duration = .milliseconds(15)
    /// The pause before the read (tests make it longer to stop the watch while a read waits).
    var settleDelay: Duration = HistoryWatch.settle
    /// When the last write signal arrived (stamped off the main actor) and when its read was handed to the chat.
    private(set) var lastSignal: Date?
    private(set) var lastDelivery: Date?
    private nonisolated static let queue = DispatchQueue(label: "app.mochisquad.history-watch", qos: .userInitiated)
    /// A read is scheduled and has not run yet.
    var scheduled: Bool { pending != nil }

    /// Watches `path` (nil stops watching). `changed` runs on the main actor, at most once per burst.
    func watch(_ path: String?, changed: @escaping @MainActor () -> Void) {
        guard path != self.path || source == nil else { return }
        stop()
        self.path = path
        guard let path else { return }
        let started = generation
        let descriptor = open(path, O_EVTONLY)
        guard descriptor >= 0 else { return }
        // The signal arrives on its own queue and is time-stamped there, so the time from the write to the signal is
        // known apart from how long the main actor (busy with drawing) takes to pick it up.
        let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: descriptor, eventMask: [.write, .extend, .delete, .rename], queue: Self.queue)
        source.setEventHandler { [weak self] in
            let gone = !source.data.isDisjoint(with: [.delete, .rename])
            let at = Date()
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    guard let self, self.generation == started else { return }
                    self.lastSignal = at
                    // A file replaced or removed is watched again at the next look; the read below still runs for it.
                    if gone { self.source?.cancel(); self.source = nil; self.path = nil }
                    guard self.pending == nil else { return }
                    self.pending = Task { @MainActor [weak self] in
                        try? await Task.sleep(for: self?.settleDelay ?? Self.settle)
                        guard let self, !Task.isCancelled, self.generation == started else { return }
                        self.pending = nil
                        self.lastDelivery = Date()
                        changed()
                    }
                }
            }
        }
        source.setCancelHandler { close(descriptor) }
        self.source = source
        source.resume()
    }

    /// Stops watching and cancels a read that was scheduled but has not run yet.
    func stop() {
        source?.cancel()
        source = nil
        pending?.cancel()
        pending = nil
        generation += 1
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
