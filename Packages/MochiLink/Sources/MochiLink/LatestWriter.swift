import Foundation

/// Writes a state to a file in the background: the caller only hands it over, and when several changes come in a row
/// only the latest is written. A write that fails keeps its state: it is tried again with the next change, on
/// `flush`, or after `retryAfter`, and `failing` says so (without the content) until a write works again.
public final class LatestWriter: @unchecked Sendable {
    private let queue: DispatchQueue
    private let lock = NSLock()
    private var waiting: (any Encodable & Sendable, URL)?
    /// Counts the states handed over, so a write takes off only its own state, not a newer one.
    private var generation = 0
    private var failed = false
    private var retryScheduled = false
    private let options: Data.WritingOptions
    /// Pause before a failed state is tried again by itself.
    public var retryAfter: TimeInterval = 5
    /// Called (on the writer's queue) whenever writing starts or stops failing.
    public var onFailing: ((Bool) -> Void)?
    /// Writes the bytes; tests hand in one that fails.
    var writeBytes: (Data, URL, Data.WritingOptions) throws -> Void = { data, file, options in try data.write(to: file, options: options) }

    public init(label: String, options: Data.WritingOptions = [.atomic]) {
        queue = DispatchQueue(label: label, qos: .utility)
        self.options = options
    }

    /// True while the latest state could not be written.
    public var failing: Bool { lock.withLock { failed } }

    public func write(_ value: some Encodable & Sendable, to file: URL) {
        let first = lock.withLock { () -> Bool in
            defer { waiting = (value, file); generation += 1 }
            return waiting == nil || failed
        }
        guard first else { return }
        queue.async { [self] in drain() }
    }

    /// Waits until everything handed over is on disk; false if the latest state could not be written (it stays
    /// waiting and is tried again).
    @discardableResult
    public func flush() -> Bool { queue.sync { drain() } }

    @discardableResult
    private func drain() -> Bool {
        guard let (value, file, taken) = lock.withLock({ waiting.map { ($0.0, $0.1, generation) } }) else { return !failing }
        let ok: Bool
        if let data = try? JSONEncoder().encode(value) { ok = (try? writeBytes(data, file, options)) != nil } else { ok = false }
        let (changed, retry) = lock.withLock { () -> (Bool, Bool) in
            // Taken off only if no newer state came in meanwhile, and only once it is on disk.
            if ok, generation == taken { waiting = nil }
            let changed = failed != !ok
            failed = !ok
            let retry = !ok && !retryScheduled
            if retry { retryScheduled = true }
            return (changed, retry)
        }
        if changed { onFailing?(!ok) }
        if retry {
            queue.asyncAfter(deadline: .now() + retryAfter) { [self] in
                lock.withLock { retryScheduled = false }
                drain()
            }
        }
        // A newer state that came in during the write goes too.
        if ok, lock.withLock({ waiting != nil }) { return drain() }
        return ok
    }
}
