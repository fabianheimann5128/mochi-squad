import Foundation

/// One pairing between a Mac and a phone, over whatever way works right now: directly in the same network (instant),
/// otherwise through the user's iCloud (a few seconds). Every message is sealed once and may arrive on both ways;
/// the sealer lets each one through only once.
///
/// Callbacks come on the main queue.
public final class LinkChannel: @unchecked Sendable {
    public let pairing: Pairing
    public let side: LinkSide
    private let sealer: Sealer
    private let local: LocalTransport
    private let cloud: CloudLink?
    /// iCloud works (true) or not (false), after every attempt.
    public var onCloudAvailability: ((Bool) -> Void)?
    /// What is wrong with iCloud right now (nil: nothing), for the app to say ("not signed in", "storage full").
    public var onCloudProblem: ((CloudProblem?) -> Void)?
    public var onMessage: ((Frame) -> Void)?
    /// Takes a frame on the main actor and says whether the app has kept it for good (saved it, or knew it). Only
    /// then is a frame from iCloud deleted there; one the app could not keep is read again later. Without it,
    /// `onMessage` gets the frame and it counts as kept. For the direct connection `onMessage` goes first if set.
    public var accept: (@MainActor (Frame) -> Bool)?
    /// True while the direct connection is up (on the phone: once the Mac proved the pairing on it).
    public var onDirect: ((Bool) -> Void)?
    /// The phone opened a direct connection that waits for the Mac's first genuine frame: say hello on it.
    public var onOpen: (() -> Void)?
    /// The phone may not look into the local network (true) or may again (false): only the user can change it, in
    /// the iPhone's settings.
    public var onLocalNetworkDenied: ((Bool) -> Void)?
    public var onTokenChange: ((Data?) -> Void)? {
        didSet { cloud?.onTokenChange = onTokenChange }
    }

    /// The local side of a link: the Mac listens, the phone looks for it.
    enum LocalTransport {
        case server(LocalServer)
        case client(LocalClient)
        /// True once written into a proved connection without an error.
        func deliver(_ data: Data, beforeProof: Bool) async -> Bool {
            switch self {
            case .server(let server): return await server.deliver(data)
            case .client(let client): return await client.deliver(data, beforeProof: beforeProof)
            }
        }
        var connected: Bool {
            switch self {
            case .server(let server): return server.connected
            case .client(let client): return client.connected
            }
        }
    }

    /// `cloudBackend`: where the iCloud way stores its frames (CloudKit unless a test hands in a stand-in).
    public init(pairing: Pairing, side: LinkSide, useCloud: Bool = CloudLink.available, changeToken: Data? = nil,
                cloudBackend: CloudBackend? = nil) {
        self.pairing = pairing
        self.side = side
        sealer = Sealer(pairing: pairing, side: side)
        local = side == .mac ? .server(LocalServer(tag: pairing.tag)) : .client(LocalClient(tag: pairing.tag))
        cloud = useCloud ? CloudLink(tag: pairing.tag, side: side, backend: cloudBackend) : nil
        cloud?.onProblem = { [weak self] problem in
            DispatchQueue.main.async {
                self?.onCloudAvailability?(problem == nil)
                self?.onCloudProblem?(problem)
            }
        }
        cloud?.changeToken = changeToken
        cloud?.receive = { [weak self] data in await self?.receiveKept(data) ?? false }
        switch local {
        case .server(let server):
            // A frame decides on the spot whether the connection that brought it is genuine.
            server.onFrame = { [weak self] data in self?.receive(data) ?? false }
            server.onChange = { [weak self] up in DispatchQueue.main.async { self?.onDirect?(up) } }
        case .client(let client):
            client.onFrame = { [weak self] in self?.receive($0) ?? false }
            client.onChange = { [weak self] up in DispatchQueue.main.async { self?.onDirect?(up) } }
            client.onOpen = { [weak self] in DispatchQueue.main.async { self?.onOpen?() } }
            client.onLocalNetworkDenied = { [weak self] denied in DispatchQueue.main.async { self?.onLocalNetworkDenied?(denied) } }
        }
    }

    public var usesCloud: Bool { cloud != nil }
    public var direct: Bool { local.connected }
    /// The phone has a direct connection open, proved or not yet.
    public var linked: Bool {
        if case .client(let client) = local { return client.open }
        return local.connected
    }

    public func start() {
        switch local {
        case .server(let server): try? server.start()
        case .client(let client): client.start()
        }
        Task { await cloud?.fetch() }
    }

    public func stop() {
        switch local {
        case .server(let server): server.stop()
        case .client(let client): client.stop()
        }
    }

    /// Sends a message: directly if the other side is connected (and proved it), otherwise also through iCloud.
    /// Throws only if it could not be sealed; a message without any way is reported as false, and then it really
    /// went nowhere: on a direct connection that is not proved yet only the phone's hello is written (the Mac's
    /// answer to it is the proof), everything else waits for the proof or takes iCloud.
    /// `viaCloud` false: only the direct way (the other side does not read iCloud); nothing is stored in iCloud then,
    /// not even for a moment.
    @discardableResult
    public func send(_ message: LinkMessage, viaCloud: Bool = true) async throws -> Bool {
        var message = message
        // A long conversation goes with as many of its latest lines as fit into one frame (and one iCloud record).
        if case .history(let lines) = message { message = .history(ChatLine.fitting(lines, budget: Self.historyBudget)) }
        let data = try sealer.seal(message)
        let news = announce(message)
        if await local.deliver(data, beforeProof: message.introduces) { return true }
        guard viaCloud, let cloud else { unannounce(news); return false }
        do { try await cloud.send(data, alert: !news.isEmpty); return true } catch { unannounce(news); return false }
    }

    /// The questions the Mac has told the phone about in this run, so each one makes a visible notification only once.
    private var announced = Set<String>()
    private let announcing = NSLock()

    /// True for the Mac's list of questions when it holds one the phone has not heard of: through iCloud that frame
    /// is marked for a visible notification. The list is sent again on every hello and after every answer; those
    /// make no second notification.
    func announces(_ message: LinkMessage) -> Bool { !announce(message).isEmpty }

    /// The questions in the message the phone has not heard of (empty: no visible notification).
    private func announce(_ message: LinkMessage) -> Set<String> {
        guard side == .mac, case .approvals(let list, _) = message else { return [] }
        let ids = Set(list.map(\.id))
        return announcing.withLock {
            let new = ids.subtracting(announced)
            announced = ids
            return new
        }
    }

    /// The frame went nowhere: its new questions are still news for the next list that is sent.
    private func unannounce(_ ids: Set<String>) {
        guard !ids.isEmpty else { return }
        announcing.withLock { announced.subtract(ids) }
    }

    /// The most a history may take in a frame: well inside a frame and an iCloud record, quick to send.
    public static let historyBudget = 400_000

    /// Looks in iCloud for what arrived (after a push, when the app becomes active, or now and then), and says what it
    /// brought: iOS wants to know after a background fetch.
    @discardableResult
    public func fetch() async -> CloudFetchResult { await cloud?.fetch() ?? .noData }

    /// Removes this pairing's messages from iCloud.
    public func clear() async { await cloud?.clear() }

    /// A frame of the direct connection: true if it is genuine (that proves the connection). Chats have receipts and
    /// operations their own ids, so a frame the app could not keep is sent again by its writer.
    @discardableResult
    private func receive(_ data: Data) -> Bool {
        let frame: Frame
        do { frame = try sealer.open(data) } catch Sealer.Failure.duplicate {
            // A copy that came the other way too is genuine, just not new.
            return true
        } catch { return false }
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            // An app that hands direct frames on without saving each at once (the phone writes in the background)
            // sets `onMessage`; otherwise `accept` decides, and a frame it could not keep may come again.
            if let onMessage = self.onMessage { onMessage(frame) }
            else if let accept = self.accept, !MainActor.assumeIsolated({ accept(frame) }) { self.sealer.forget(frame.id) }
        }
        return true
    }

    /// A frame from iCloud: true once the app has kept it (or it is a copy, or not one to keep: damaged, too old).
    /// Until then it stays in iCloud, and the sealer lets the same frame through again next time.
    private func receiveKept(_ data: Data) async -> Bool {
        let frame: Frame
        do { frame = try sealer.open(data) } catch Sealer.Failure.duplicate { return true } catch { return true }
        let kept: Bool = await MainActor.run {
            if let accept = self.accept { return accept(frame) }
            if let onMessage = self.onMessage { onMessage(frame); return true }
            return false
        }
        if !kept { sealer.forget(frame.id) }
        return kept
    }
}
