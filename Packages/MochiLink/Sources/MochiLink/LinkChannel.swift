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
    public var onCloudAvailability: ((Bool) -> Void)?
    public var onMessage: ((Frame) -> Void)?
    /// True while the direct connection is up (on the phone: once the Mac proved the pairing on it).
    public var onDirect: ((Bool) -> Void)?
    /// The phone opened a direct connection that waits for the Mac's first genuine frame: say hello on it.
    public var onOpen: (() -> Void)?
    public var onTokenChange: ((Data?) -> Void)? {
        didSet { cloud?.onTokenChange = onTokenChange }
    }

    /// The local side of a link: the Mac listens, the phone looks for it.
    enum LocalTransport {
        case server(LocalServer)
        case client(LocalClient)
        func send(_ data: Data, beforeProof: Bool) -> Bool {
            switch self {
            case .server(let server): return server.send(data)
            case .client(let client): return client.send(data, beforeProof: beforeProof)
            }
        }
        var connected: Bool {
            switch self {
            case .server(let server): return server.connected
            case .client(let client): return client.connected
            }
        }
    }

    public init(pairing: Pairing, side: LinkSide, useCloud: Bool = CloudLink.available, changeToken: Data? = nil) {
        self.pairing = pairing
        self.side = side
        sealer = Sealer(pairing: pairing, side: side)
        local = side == .mac ? .server(LocalServer(tag: pairing.tag)) : .client(LocalClient(tag: pairing.tag))
        cloud = useCloud ? CloudLink(tag: pairing.tag, side: side) : nil
        cloud?.onProblem = { [weak self] problem in
            DispatchQueue.main.async { self?.onCloudAvailability?(problem == nil) }
        }
        cloud?.changeToken = changeToken
        cloud?.onFrame = { [weak self] in self?.receive($0) }
        switch local {
        case .server(let server):
            // A frame decides on the spot whether the connection that brought it is genuine.
            server.onFrame = { [weak self] data in self?.receive(data) ?? false }
            server.onChange = { [weak self] up in DispatchQueue.main.async { self?.onDirect?(up) } }
        case .client(let client):
            client.onFrame = { [weak self] in self?.receive($0) ?? false }
            client.onChange = { [weak self] up in DispatchQueue.main.async { self?.onDirect?(up) } }
            client.onOpen = { [weak self] in DispatchQueue.main.async { self?.onOpen?() } }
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
    @discardableResult
    public func send(_ message: LinkMessage) async throws -> Bool {
        let data = try sealer.seal(message)
        if local.send(data, beforeProof: message.introduces) { return true }
        guard let cloud else { return false }
        do { try await cloud.send(data); return true } catch { return false }
    }

    /// Looks in iCloud for what arrived (after a push, when the app becomes active, or now and then).
    public func fetch() async { await cloud?.fetch() }

    /// Removes this pairing's messages from iCloud.
    public func clear() async { await cloud?.clear() }

    @discardableResult
    private func receive(_ data: Data) -> Bool {
        let frame: Frame
        do { frame = try sealer.open(data) } catch Sealer.Failure.duplicate {
            // A copy that came the other way too is genuine, just not new.
            return true
        } catch { return false }
        DispatchQueue.main.async { [weak self] in self?.onMessage?(frame) }
        return true
    }
}
