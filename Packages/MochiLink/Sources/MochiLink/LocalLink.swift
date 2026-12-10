import Foundation
import Network

/// The service type both apps use in the local network (listed under NSBonjourServices in the iPhone app).
public let localServiceType = "_mochisquad._tcp"

/// TCP for the direct way: small frames go out at once (no Nagle delay), and a peer that vanished without a word (the
/// phone left the Wi-Fi, the Mac went to sleep) is noticed within seconds instead of minutes, so the next message takes
/// iCloud instead of disappearing into a dead connection.
enum LocalTCP {
    static let keepaliveIdle = 4, keepaliveInterval = 2, keepaliveCount = 3
    /// Unacknowledged data is given up on after this long: the connection counts as gone.
    static let dropAfter = 10
    static let connectWithin = 6

    static func parameters() -> NWParameters {
        let tcp = NWProtocolTCP.Options()
        tcp.noDelay = true
        tcp.enableKeepalive = true
        tcp.keepaliveIdle = keepaliveIdle
        tcp.keepaliveInterval = keepaliveInterval
        tcp.keepaliveCount = keepaliveCount
        tcp.connectionDropTime = dropAfter
        tcp.connectionTimeout = connectWithin
        let parameters = NWParameters(tls: nil, tcp: tcp)
        parameters.includePeerToPeer = true
        return parameters
    }
}

/// Frames on a TCP stream: a 4-byte length (big endian), then the sealed frame. What is inside is already
/// encrypted and authenticated by `Sealer`; the stream itself needs no further protection.
enum Framing {
    static func pack(_ data: Data) -> Data {
        var length = UInt32(data.count).bigEndian
        return Data(bytes: &length, count: 4) + data
    }

    /// Writes one frame and waits for the network's word on it: false if the write failed.
    static func write(_ data: Data, to connection: NWConnection) async -> Bool {
        await withCheckedContinuation { done in
            connection.send(content: pack(data), completion: .contentProcessed { error in done.resume(returning: error == nil) })
        }
    }

    /// Reads one frame after another and hands each to `handle`; stops on an error or a frame that is too large.
    static func receive(on connection: NWConnection, _ handle: @escaping (Data) -> Void, ended: @escaping () -> Void) {
        connection.receive(minimumIncompleteLength: 4, maximumLength: 4) { head, _, complete, error in
            guard let head, head.count == 4, error == nil else { return ended() }
            let length = Int(head.withUnsafeBytes { $0.loadUnaligned(as: UInt32.self).bigEndian })
            guard length > 0, length <= Sealer.maxFrame else { connection.cancel(); return ended() }
            connection.receive(minimumIncompleteLength: length, maximumLength: length) { body, _, _, error in
                guard let body, body.count == length, error == nil else { return ended() }
                handle(body)
                if complete { return ended() }
                receive(on: connection, handle, ended: ended)
            }
        }
    }
}

/// The Mac's side of the direct connection: it announces itself in the local network under the pairing's tag
/// and accepts the phone. A connection that does not speak with the pairing's key is closed at once.
public final class LocalServer: @unchecked Sendable {
    private let queue = DispatchQueue(label: "mochi.link.local.server")
    private var listener: NWListener?
    private var connections = [ObjectIdentifier: NWConnection]()
    private var trusted = Set<ObjectIdentifier>()
    private let tag: String
    /// Every received frame, with a way to say whether it was genuine (false closes the connection).
    public var onFrame: ((Data) -> Bool)?
    public var onChange: ((Bool) -> Void)?
    public var port: UInt16? { queue.sync { readyPort } }

    public init(tag: String) { self.tag = tag }

    private var readyPort: UInt16?

    /// Starts listening. `announce: false` skips Bonjour (for tests).
    public func start(announce: Bool = true) throws {
        let listener = try NWListener(using: LocalTCP.parameters())
        if announce { listener.service = NWListener.Service(name: tag, type: localServiceType) }
        listener.newConnectionHandler = { [weak self] connection in self?.accept(connection) }
        listener.stateUpdateHandler = { [weak self, weak listener] state in
            guard let self, self.listener === listener else { return }
            if case .ready = state { self.readyPort = listener?.port?.rawValue }
        }
        queue.sync {
            readyPort = nil
            self.listener?.cancel()
            self.listener = listener
            listener.start(queue: queue)
        }
    }

    public func stop() {
        queue.sync {
            readyPort = nil
            listener?.cancel(); listener = nil
            connections.values.forEach { $0.cancel() }
            connections = [:]; trusted = []
        }
        onChange?(false)
    }

    /// True while a phone that proved the pairing is connected.
    public var connected: Bool { queue.sync { !trusted.isEmpty } }

    /// Sends to every phone connection that proved the pairing. False if there is none.
    @discardableResult
    public func send(_ data: Data) -> Bool {
        queue.sync {
            let targets = connections.filter { trusted.contains($0.key) }.map(\.value)
            targets.forEach { $0.send(content: Framing.pack(data), completion: .contentProcessed { _ in }) }
            return !targets.isEmpty
        }
    }

    /// Like `send`, but true only once the frame was written into at least one proved connection without an error
    /// (the network can go away between the check and the write): then the caller still has iCloud.
    public func deliver(_ data: Data) async -> Bool {
        let targets = queue.sync { connections.filter { trusted.contains($0.key) }.map(\.value) }
        guard !targets.isEmpty else { return false }
        var any = false
        for target in targets where await Framing.write(data, to: target) { any = true }
        return any
    }

    private func accept(_ connection: NWConnection) {
        let key = ObjectIdentifier(connection)
        connections[key] = connection
        connection.stateUpdateHandler = { [weak self] state in
            switch state {
            case .failed, .cancelled: self?.drop(key)
            default: break
            }
        }
        // The phone's network went away under the connection: it is gone, the next frame takes iCloud.
        connection.viabilityUpdateHandler = { [weak self] viable in if !viable { self?.drop(key) } }
        connection.start(queue: queue)
        Framing.receive(on: connection, { [weak self] data in
            guard let self else { return }
            if self.onFrame?(data) == true {
                if self.trusted.insert(key).inserted { self.onChange?(true) }
            } else if !self.trusted.contains(key) {
                // The first frame must be genuine; a stranger is not kept waiting.
                connection.cancel()
            }
        }, ended: { [weak self] in self?.drop(key) })
    }

    private func drop(_ key: ObjectIdentifier) {
        connections[key]?.cancel()
        connections[key] = nil
        if trusted.remove(key) != nil, trusted.isEmpty { onChange?(false) }
    }
}

/// The phone's side: it looks for its Mac in the local network and keeps one connection open while the app is
/// in use. Away from that network it simply finds nothing; the other transport carries the messages then.
public final class LocalClient: @unchecked Sendable {
    private let queue = DispatchQueue(label: "mochi.link.local.client")
    private var browser: NWBrowser?
    private var connection: NWConnection?
    private var target: NWEndpoint?
    private let tag: String
    /// Every received frame, with a way to say whether it was genuine (sealed by the paired Mac).
    public var onFrame: ((Data) -> Bool)?
    /// Called with true once the Mac proved the pairing on a connection, with false when it is gone.
    public var onChange: ((Bool) -> Void)?
    /// Called when a connection opened and waits for the Mac to prove itself: the moment to say hello.
    public var onOpen: (() -> Void)?
    /// Called with true when iOS does not let the app look into the local network (the user tapped "Don't Allow" on
    /// the local network question), with false once it does again. Without that permission the Mac is never found.
    public var onLocalNetworkDenied: ((Bool) -> Void)?
    private var running = false
    /// Watches the phone's network: after a switch (Wi-Fi to mobile data and back) the connection is made anew at once.
    private var monitor: NWPathMonitor?
    private var interfaces: [String]?
    /// Whatever answers at the address counts as the Mac only after its first genuine frame.
    private var confirmed = false
    /// Without that frame within this time the connection is dropped and tried again.
    let confirmWithin: TimeInterval

    public init(tag: String, confirmWithin: TimeInterval = 8) { self.tag = tag; self.confirmWithin = confirmWithin }

    /// Starts looking for the Mac; `endpoint` connects to a known address instead (for tests).
    public func start(endpoint: NWEndpoint? = nil) {
        queue.async { [self] in
            guard !running else { return }
            running = true
            watchNetwork()
            if let endpoint { target = endpoint; connect(endpoint); return }
            let parameters = NWParameters()
            parameters.includePeerToPeer = true
            let browser = NWBrowser(for: .bonjour(type: localServiceType, domain: nil), using: parameters)
            browser.browseResultsChangedHandler = { [weak self] results, _ in
                guard let self, self.connection == nil else { return }
                if let found = results.first(where: {
                    if case .service(let name, _, _, _) = $0.endpoint { return name == self.tag } else { return false }
                }) {
                    self.target = found.endpoint
                    self.connect(found.endpoint)
                }
            }
            browser.stateUpdateHandler = { [weak self, weak browser] state in
                guard let self, let browser, self.browser === browser,
                      let denied = Self.localNetworkDenied(state) else { return }
                self.onLocalNetworkDenied?(denied)
            }
            self.browser = browser
            browser.start(queue: queue)
        }
    }

    /// `kDNSServiceErr_PolicyDenied`: iOS refuses the local network to this app.
    static let policyDenied: DNSServiceErrorType = -65570

    /// What a state of the browser says about the local network permission: true denied, false allowed (the browser
    /// runs), nil nothing new (still setting up, or another problem such as no Wi-Fi).
    static func localNetworkDenied(_ state: NWBrowser.State) -> Bool? {
        switch state {
        case .ready: return false
        case .waiting(let error), .failed(let error):
            if case .dns(let code) = error, code == policyDenied { return true }
            return nil
        default: return nil
        }
    }

    public func stop() {
        queue.sync {
            running = false
            browser?.cancel(); browser = nil
            connection?.cancel(); connection = nil
            monitor?.cancel(); monitor = nil; interfaces = nil
            confirmed = false
        }
    }

    private func watchNetwork() {
        let monitor = NWPathMonitor()
        monitor.pathUpdateHandler = { [weak self] path in
            guard let self, self.running else { return }
            let now = path.availableInterfaces.map(\.name)
            defer { self.interfaces = now }
            // The first report is the network as it is; a later different one is a switch.
            guard let before = self.interfaces, before != now else { return }
            self.networkChanged()
        }
        monitor.start(queue: queue)
        self.monitor = monitor
    }

    /// The network changed: a connection over the old one is dropped and the Mac looked for again right away.
    private func networkChanged() {
        if let connection { lost(connection, retryAfter: 0.3) }
    }

    /// True while the paired Mac is connected and has proved it with a genuine frame.
    public var connected: Bool { queue.sync { confirmed && connection?.state == .ready } }
    /// True while a connection is open, also before the other end has proved anything.
    public var open: Bool { queue.sync { connection?.state == .ready } }

    /// Writes a frame into an open connection. True only if the paired Mac is known to be at the other end: before
    /// that, the caller also takes the other way (iCloud), since an open connection alone proves nothing.
    /// `beforeProof` false: nothing is written until the Mac has proved itself. A message written into such a
    /// connection may arrive although the call says false; an older Mac without an inbox would then take a message
    /// sent again as a second one. Only the introduction goes out before the proof (LinkChannel).
    @discardableResult
    public func send(_ data: Data, beforeProof: Bool = true) -> Bool {
        queue.sync {
            guard let connection, connection.state == .ready, confirmed || beforeProof else { return false }
            connection.send(content: Framing.pack(data), completion: .contentProcessed { _ in })
            return confirmed
        }
    }

    /// Like `send`, but true only once the frame was written without an error: a connection that broke during the
    /// write (the phone left the Wi-Fi) reports false, and the caller takes iCloud.
    public func deliver(_ data: Data, beforeProof: Bool = true) async -> Bool {
        let target: (NWConnection, Bool)? = queue.sync {
            guard let connection, connection.state == .ready, confirmed || beforeProof else { return nil }
            return (connection, confirmed)
        }
        guard let (connection, proved) = target else { return false }
        return await Framing.write(data, to: connection) && proved
    }

    private func connect(_ endpoint: NWEndpoint) {
        let connection = NWConnection(to: endpoint, using: LocalTCP.parameters())
        self.connection = connection
        connection.viabilityUpdateHandler = { [weak self, weak connection] viable in
            guard let self, let connection, !viable else { return }
            self.lost(connection)
        }
        connection.stateUpdateHandler = { [weak self, weak connection] state in
            guard let self, let connection else { return }
            switch state {
            case .ready:
                self.confirmed = false
                Framing.receive(on: connection, { [weak self, weak connection] data in
                    guard let self, let connection, self.connection === connection else { return }
                    if self.onFrame?(data) == true, !self.confirmed {
                        self.confirmed = true
                        self.onChange?(true)
                    }
                }, ended: { [weak self] in self?.lost(connection) })
                self.onOpen?()
                // Something answers but never proves to be the Mac: try again instead of waiting for ever.
                self.queue.asyncAfter(deadline: .now() + self.confirmWithin) { [weak self, weak connection] in
                    guard let self, let connection, self.connection === connection, !self.confirmed else { return }
                    self.lost(connection)
                }
            case .failed, .cancelled:
                self.lost(connection)
            case .waiting:
                // The Mac is not listening (yet), e.g. right after it restarted: a waiting connection would
                // stay put until the network changes, so it is dropped and tried again shortly.
                self.lost(connection)
            default: break
            }
        }
        connection.start(queue: queue)
    }

    /// A lost connection is tried again a moment later while the app is in use.
    private func lost(_ old: NWConnection, retryAfter pause: TimeInterval = 3) {
        guard connection === old else { return }
        old.cancel()
        connection = nil
        let was = confirmed
        confirmed = false
        if was { onChange?(false) }
        guard running, let target else { return }
        queue.asyncAfter(deadline: .now() + pause) { [weak self] in
            guard let self, self.running, self.connection == nil else { return }
            self.connect(target)
        }
    }
}
