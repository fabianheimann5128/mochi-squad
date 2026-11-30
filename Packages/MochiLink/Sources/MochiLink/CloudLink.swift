import Foundation

/// One sealed frame as it is kept in the user's iCloud: which pairing it belongs to, which side it is for, the sealed
/// bytes, and when iCloud stored it.
public struct CloudFrame: Equatable, Sendable {
    public let id: String
    public let tag: String
    public let to: String
    public let payload: Data
    /// When iCloud stored it (nil before it was stored).
    public let created: Date?
    public init(id: String = UUID().uuidString, tag: String, to: String, payload: Data, created: Date? = nil) {
        self.id = id; self.tag = tag; self.to = to; self.payload = payload; self.created = created
    }
}

/// What changed in the zone since a token.
public struct CloudChanges: Sendable {
    public var frames: [CloudFrame]
    public var token: Data?
    public var more: Bool
    public init(frames: [CloudFrame], token: Data?, more: Bool) { self.frames = frames; self.token = token; self.more = more }
}

/// What can go wrong on the way through iCloud, in the terms the link acts on.
public enum CloudProblem: Error, Equatable, Sendable {
    /// No iCloud account on this device (signed out, restricted).
    case noAccount
    /// The user's iCloud storage is full: nothing new can be stored.
    case full
    /// The token is too old: read the zone from its start again.
    case tokenExpired
    /// The zone is gone (the user deleted the app's iCloud data, or another account is signed in): create it again.
    case zoneGone
    /// Worth another try, after this many seconds if iCloud said so (network, busy, rate limit).
    case temporary(retryAfter: Double?)
    /// The frame is larger than a record may be.
    case tooLarge
    case other(String)
}

/// The storage under the iCloud way: CloudKit in the apps, an in-memory stand-in in the tests.
public protocol CloudBackend: AnyObject, Sendable {
    /// Makes sure the account is there and the zone and this side's push subscription exist.
    func prepare(side: LinkSide) async throws
    func save(_ frame: CloudFrame) async throws
    func changes(since token: Data?) async throws -> CloudChanges
    /// Deletes these records; one that is gone already counts as deleted.
    func delete(_ ids: [String]) async throws
}

/// The way through the user's own iCloud, for when phone and Mac are not in the same network. Frames are stored as
/// records in the private database of the user's iCloud account (which only their own devices can reach), already
/// sealed, and deleted once the other side has read them. There is no server of Mochi Squad in between.
///
/// Both apps need the iCloud entitlement for `containerID`. Without it (a build from source), CloudKit would stop the
/// app, so `available` must be checked first and the link then works in the local network only.
public final class CloudLink: @unchecked Sendable {
    public static let containerID = "iCloud.dev.mochisquad.link"
    static let zoneName = "MochiLink"
    static let recordType = "LinkFrame"
    /// A CloudKit record may hold 1 MB in all; the frame stays well below, with room for the other fields.
    public static let maxPayload = 900_000
    /// Records older than this are removed by whoever looks (Sealer refuses them anyway): frames the other side never
    /// read, because it was gone, unpaired or had no iCloud, do not stay in the user's iCloud for ever.
    public static let expireAfter = Sealer.maxAge
    /// How often the whole zone is looked through for such records.
    static let sweepEvery: TimeInterval = 6 * 3600

    private let tag: String
    private let side: LinkSide
    private let backend: CloudBackend
    private let queue = DispatchQueue(label: "mochi.link.cloud")
    private var prepared = false
    private var fetching = false
    private var again = false
    private var lastSweep: Date?
    private var _changeToken: Data?
    /// Where reading the zone's changes left off; kept by the app between launches.
    public var changeToken: Data? {
        get { queue.sync { _changeToken } }
        set { queue.sync { _changeToken = newValue } }
    }
    public var onFrame: ((Data) -> Void)?
    public var onTokenChange: ((Data?) -> Void)?
    /// The last problem (nil: iCloud works), for the app to show ("not signed in", "storage full").
    public var onProblem: ((CloudProblem?) -> Void)?
    /// Pause before another attempt to store a frame, unless iCloud names one (shortened in tests).
    var retryPause: TimeInterval = 1.5

    /// True if this build may use iCloud at all. Without the entitlement CloudKit would end the app.
    public static var available: Bool {
        #if os(macOS)
        guard let task = SecTaskCreateFromSelf(nil),
              let value = SecTaskCopyValueForEntitlement(task, "com.apple.developer.icloud-container-identifiers" as CFString, nil) as? [String]
        else { return false }
        return value.contains(containerID)
        #else
        return true
        #endif
    }

    public init(tag: String, side: LinkSide, backend: CloudBackend? = nil) {
        self.tag = tag
        self.side = side
        self.backend = backend ?? CloudKitBackend()
    }

    private func ensurePrepared() async throws {
        if queue.sync(execute: { prepared }) { return }
        try await backend.prepare(side: side)
        queue.sync { prepared = true }
    }

    /// After these the zone or the account may be another one: prepare again before the next step.
    private func forget(after problem: CloudProblem) {
        switch problem {
        case .noAccount, .zoneGone: queue.sync { prepared = false }
        default: break
        }
    }

    /// Stores a sealed frame for the other side. A passing problem (network, busy, a zone to make anew) gets up to
    /// two more tries.
    public func send(_ data: Data) async throws {
        guard data.count <= Self.maxPayload else { throw CloudProblem.tooLarge }
        let frame = CloudFrame(tag: tag, to: side.other.rawValue, payload: data)
        var attempt = 0
        while true {
            attempt += 1
            do {
                try await ensurePrepared()
                try await backend.save(frame)
                onProblem?(nil)
                return
            } catch let problem as CloudProblem {
                forget(after: problem)
                let retry: Bool
                switch problem {
                case .temporary(let after):
                    retry = attempt < 3
                    if retry { try? await Task.sleep(for: .seconds(min(after ?? retryPause, 10))) }
                case .zoneGone: retry = attempt < 3
                default: retry = false
                }
                if !retry { onProblem?(problem); throw problem }
            }
        }
    }

    /// Reads what is new in the zone: frames for this side are handed on (in the order iCloud stored them) and
    /// deleted, everything else is left. Called on a push from iCloud, when the app becomes active, and every few
    /// seconds while no direct connection is up.
    public func fetch(now: Date = Date()) async {
        let start: Bool = queue.sync {
            if fetching { again = true; return false }
            fetching = true; return true
        }
        guard start else { return }
        var restarted = false
        repeat {
            do {
                try await ensurePrepared()
                try await readChanges()
                if queue.sync(execute: { lastSweep.map { now.timeIntervalSince($0) > Self.sweepEvery } ?? true }) {
                    try await sweep(now: now)
                    queue.sync { lastSweep = now }
                }
                onProblem?(nil)
            } catch let problem as CloudProblem where (problem == .tokenExpired || problem == .zoneGone) && !restarted {
                // Read again from the start (a zone made anew starts empty).
                forget(after: problem)
                setToken(nil)
                restarted = true
                continue
            } catch let problem as CloudProblem {
                forget(after: problem)
                onProblem?(problem)
            } catch {
                onProblem?(.other(error.localizedDescription))
            }
            let finished = queue.sync {
                if again { again = false; return false }
                fetching = false
                return true
            }
            if finished { return }
        } while true
    }

    private func setToken(_ token: Data?) {
        queue.sync { _changeToken = token }
        onTokenChange?(token)
    }

    private func readChanges() async throws {
        var more = true
        while more {
            let changes = try await backend.changes(since: changeToken)
            // CloudKit gives no order: the frames go on in the order they were stored.
            let mine = changes.frames.filter { $0.tag == tag && $0.to == side.rawValue }
                .sorted { ($0.created ?? .distantPast) < ($1.created ?? .distantPast) }
            for frame in mine { onFrame?(frame.payload) }
            try await backend.delete(mine.map(\.id))
            more = changes.more
            setToken(changes.token)
        }
    }

    /// Removes records nobody will read any more: older than `expireAfter`, whichever pairing and side they are for.
    private func sweep(now: Date) async throws {
        var token: Data?
        while true {
            let changes = try await backend.changes(since: token)
            let old = changes.frames.filter { $0.created.map { now.timeIntervalSince($0) > Self.expireAfter } == true }
            try await backend.delete(old.map(\.id))
            guard changes.more else { return }
            token = changes.token
        }
    }

    /// Removes everything of this pairing from iCloud, when the pairing ends.
    public func clear() async {
        do {
            try await ensurePrepared()
            var token: Data?
            while true {
                let changes = try await backend.changes(since: token)
                try await backend.delete(changes.frames.filter { $0.tag == tag }.map(\.id))
                guard changes.more else { return }
                token = changes.token
            }
        } catch let problem as CloudProblem {
            onProblem?(problem)
        } catch { onProblem?(.other(error.localizedDescription)) }
    }
}

/// A stand-in for iCloud in memory, shared by both sides of a test: what one side stores, the other reads.
public final class MemoryCloud: CloudBackend, @unchecked Sendable {
    private let lock = NSLock()
    /// Every change in order: a stored frame, or a deletion (frame nil).
    private var log = [(id: String, frame: CloudFrame?)]()
    private var stored = [String: CloudFrame]()
    /// Problems the next calls throw, one per call, in order.
    public var failSave = [CloudProblem]()
    public var failChanges = [CloudProblem]()
    public var account = true
    /// How many changes one call returns at most (to test `more`).
    public var pageSize = 100
    public private(set) var saves = 0
    public var clock: () -> Date = Date.init

    public init() {}

    public var count: Int { lock.withLock { stored.count } }
    public var frames: [CloudFrame] { lock.withLock { Array(stored.values) } }

    public func prepare(side: LinkSide) async throws {
        guard lock.withLock({ account }) else { throw CloudProblem.noAccount }
    }

    public func save(_ frame: CloudFrame) async throws {
        try lock.withLock {
            guard account else { throw CloudProblem.noAccount }
            if !failSave.isEmpty { throw failSave.removeFirst() }
            saves += 1
            let kept = CloudFrame(id: frame.id, tag: frame.tag, to: frame.to, payload: frame.payload, created: frame.created ?? clock())
            stored[frame.id] = kept
            log.append((frame.id, kept))
        }
    }

    /// Puts a frame in as if it had been stored at its `created` time (for old records).
    public func insert(_ frame: CloudFrame) {
        lock.withLock { stored[frame.id] = frame; log.append((frame.id, frame)) }
    }

    public func changes(since token: Data?) async throws -> CloudChanges {
        try lock.withLock {
            if !failChanges.isEmpty { throw failChanges.removeFirst() }
            let start = token.flatMap { Int(String(decoding: $0, as: UTF8.self)) } ?? 0
            guard start <= log.count else { throw CloudProblem.tokenExpired }
            let end = min(log.count, start + pageSize)
            // Like CloudKit: the latest state of each record changed in this window, deletions left out.
            var seen = Set<String>()
            var frames = [CloudFrame]()
            for entry in log[start..<end] where seen.insert(entry.id).inserted {
                if let frame = stored[entry.id] { frames.append(frame) }
            }
            return CloudChanges(frames: frames, token: Data(String(end).utf8), more: end < log.count)
        }
    }

    public func delete(_ ids: [String]) async throws {
        lock.withLock {
            for id in ids where stored.removeValue(forKey: id) != nil { log.append((id, nil)) }
        }
    }
}
