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
    /// The frame brings a question the phone has not been told about: iCloud shows a visible notification for it on
    /// the phone, also when the app is not running (only the mark is readable there, never what the question says).
    public let alert: Bool
    public init(id: String = UUID().uuidString, tag: String, to: String, payload: Data, created: Date? = nil, alert: Bool = false) {
        self.id = id; self.tag = tag; self.to = to; self.payload = payload; self.created = created; self.alert = alert
    }
}

/// What changed in the zone since a token.
public struct CloudChanges: Sendable {
    public var frames: [CloudFrame]
    public var token: Data?
    public var more: Bool
    /// A record of this page could not be read for now (not one of another app's or an unknown kind): the page is
    /// read again later instead of being passed with its token.
    public var incomplete: Bool
    public init(frames: [CloudFrame], token: Data?, more: Bool, incomplete: Bool = false) {
        self.frames = frames; self.token = token; self.more = more; self.incomplete = incomplete
    }
}

/// What one look into iCloud brought, for iOS's background fetch.
public enum CloudFetchResult: Sendable, Equatable {
    /// At least one new frame was taken by the app.
    case newData
    /// Read, nothing new.
    case noData
    /// Could not read (no account, no network), or a frame is waiting for the app to take it.
    case failed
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
    /// Callers that joined a look already under way: they learn its outcome when it ends, not before.
    private var joined = [CheckedContinuation<CloudFetchResult, Never>]()
    /// The last problem storing a frame (storage full, signed out): a successful read does not make it go away,
    /// only a frame stored again does.
    private var writeProblem: CloudProblem?
    private var lastSweep: Date?
    private var _changeToken: Data?
    /// Where reading the zone's changes left off; kept by the app between launches.
    public var changeToken: Data? {
        get { queue.sync { _changeToken } }
        set { queue.sync { _changeToken = newValue } }
    }
    /// Hands a frame to the app; the frame counts as taken once this returns (tests, older callers).
    public var onFrame: ((Data) -> Void)?
    /// Hands a frame to the app and says whether the app has kept it for good (saved it, or knows it already). A frame
    /// is deleted from iCloud, and the place where reading left off moves past it, only after a true: one the app
    /// could not keep yet (it was ending, its disk was full) is read again next time. Without a receiver nothing is
    /// taken at all.
    public var receive: ((Data) async -> Bool)?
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
    /// two more tries. `alert`: the phone shows a visible notification for it (see `CloudFrame.alert`).
    public func send(_ data: Data, alert: Bool = false) async throws {
        guard data.count <= Self.maxPayload else { throw CloudProblem.tooLarge }
        let frame = CloudFrame(tag: tag, to: side.other.rawValue, payload: data, alert: alert)
        var attempt = 0
        while true {
            attempt += 1
            do {
                try await ensurePrepared()
                try await backend.save(frame)
                queue.sync { writeProblem = nil }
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
                if !retry {
                    if problem == .full || problem == .noAccount { queue.sync { writeProblem = problem } }
                    onProblem?(problem)
                    throw problem
                }
            }
        }
    }

    /// Reads what is new in the zone: frames for this side are handed on (in the order iCloud stored them) and
    /// deleted once the app kept them, everything else is left. Called on a push from iCloud, when the app becomes
    /// active, and every few seconds while no direct connection is up. A call while a look is under way waits for
    /// that look (and the one more it asks for) to end, so iOS hears the real outcome of a background fetch.
    @discardableResult
    public func fetch(now: Date = Date()) async -> CloudFetchResult {
        let start: Bool = queue.sync {
            if fetching { again = true; return false }
            fetching = true; return true
        }
        guard start else {
            return await withCheckedContinuation { waiter in
                let late: CloudFetchResult? = queue.sync {
                    // The look ended in between: nothing to wait for.
                    guard fetching else { return .noData }
                    joined.append(waiter)
                    return nil
                }
                if let late { waiter.resume(returning: late) }
            }
        }
        var restarted = false
        var outcome = CloudFetchResult.noData
        repeat {
            var failed = false
            do {
                try await ensurePrepared()
                if try await readChanges() { outcome = .newData }
                if queue.sync(execute: { lastSweep.map { now.timeIntervalSince($0) > Self.sweepEvery } ?? true }) {
                    try await sweep(now: now)
                    queue.sync { lastSweep = now }
                }
                // Reading works, so the account is there; storage full stays until a frame is stored again.
                onProblem?(queue.sync { () -> CloudProblem? in
                    if writeProblem == .noAccount { writeProblem = nil }
                    return writeProblem
                })
            } catch let problem as CloudProblem where (problem == .tokenExpired || problem == .zoneGone) && !restarted {
                // Read again from the start (a zone made anew starts empty).
                forget(after: problem)
                setToken(nil)
                restarted = true
                continue
            } catch CloudLink.Waiting.receiver {
                failed = true
            } catch let problem as CloudProblem {
                forget(after: problem)
                onProblem?(problem)
                failed = true
            } catch {
                onProblem?(.other(error.localizedDescription))
                failed = true
            }
            if failed, outcome != .newData { outcome = .failed }
            let waiting: [CheckedContinuation<CloudFetchResult, Never>]? = queue.sync {
                if again { again = false; return nil }
                fetching = false
                defer { joined = [] }
                return joined
            }
            if let waiting {
                waiting.forEach { $0.resume(returning: outcome) }
                return outcome
            }
        } while true
    }

    /// The app did not keep a frame: reading stops there and goes on from the same place next time.
    enum Waiting: Error { case receiver }

    private func setToken(_ token: Data?) {
        queue.sync { _changeToken = token }
        onTokenChange?(token)
    }

    /// True if the app took at least one new frame.
    private func readChanges() async throws -> Bool {
        var more = true
        var took = false
        while more {
            let changes = try await backend.changes(since: changeToken)
            // CloudKit gives no order: the frames go on in the order they were stored.
            let mine = changes.frames.filter { $0.tag == tag && $0.to == side.rawValue }
                .sorted { ($0.created ?? .distantPast, $0.id) < ($1.created ?? .distantPast, $1.id) }
            var kept = [String]()
            var held = false
            for frame in mine {
                if await hand(frame.payload) { kept.append(frame.id) } else { held = true; break }
            }
            // Deleted only once kept: a frame the app did not keep stays for the next look, and so does everything
            // after it, in order.
            try await backend.delete(kept)
            if !kept.isEmpty { took = true }
            if held { throw Waiting.receiver }
            // A record that could not be read for now: the page is read again next time, its token is not passed.
            if changes.incomplete { return took }
            more = changes.more
            setToken(changes.token)
        }
        return took
    }

    /// Gives a frame to the app: true once the app has kept it.
    private func hand(_ payload: Data) async -> Bool {
        if let receive { return await receive(payload) }
        if let onFrame { onFrame(payload); return true }
        return false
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
            let kept = CloudFrame(id: frame.id, tag: frame.tag, to: frame.to, payload: frame.payload, created: frame.created ?? clock(),
                                  alert: frame.alert)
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
            // Signed out: nothing of the private database can be read any more, also by a link prepared before.
            guard account else { throw CloudProblem.noAccount }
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
        try lock.withLock {
            guard account else { throw CloudProblem.noAccount }
            for id in ids where stored.removeValue(forKey: id) != nil { log.append((id, nil)) }
        }
    }
}
