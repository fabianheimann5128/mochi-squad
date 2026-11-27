import Foundation
import Network

/// The service type both apps use in the local network (listed under NSBonjourServices in the iPhone app).
public let localServiceType = "_mochisquad._tcp"

/// Frames on a TCP stream: a 4-byte length (big endian), then the sealed frame. What is inside is already
/// encrypted and authenticated by `Sealer`; the stream itself needs no further protection.
enum Framing {
    static func pack(_ data: Data) -> Data {
        var length = UInt32(data.count).bigEndian
        return Data(bytes: &length, count: 4) + data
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
        let parameters = NWParameters.tcp
        parameters.includePeerToPeer = true
        let listener = try NWListener(using: parameters)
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

    private func accept(_ connection: NWConnection) {
        let key = ObjectIdentifier(connection)
        connections[key] = connection
        connection.stateUpdateHandler = { [weak self] state in
            switch state {
            case .failed, .cancelled: self?.drop(key)
            default: break
            }
        }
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
    public var onFrame: ((Data) -> Void)?
    /// Called with true once a connection is ready, with false when it is gone.
    public var onChange: ((Bool) -> Void)?
    private var running = false

    public init(tag: String) { self.tag = tag }

    /// Starts looking for the Mac; `endpoint` connects to a known address instead (for tests).
    public func start(endpoint: NWEndpoint? = nil) {
        queue.async { [self] in
            guard !running else { return }
            running = true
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
            browser.start(queue: queue)
            self.browser = browser
        }
    }

    public func stop() {
        queue.sync {
            running = false
            browser?.cancel(); browser = nil
            connection?.cancel(); connection = nil
        }
    }

    public var connected: Bool { queue.sync { connection?.state == .ready } }

    @discardableResult
    public func send(_ data: Data) -> Bool {
        queue.sync {
            guard let connection, connection.state == .ready else { return false }
            connection.send(content: Framing.pack(data), completion: .contentProcessed { _ in })
            return true
        }
    }

    private func connect(_ endpoint: NWEndpoint) {
        let parameters = NWParameters.tcp
        parameters.includePeerToPeer = true
        let connection = NWConnection(to: endpoint, using: parameters)
        self.connection = connection
        connection.stateUpdateHandler = { [weak self, weak connection] state in
            guard let self, let connection else { return }
            switch state {
            case .ready:
                self.onChange?(true)
                Framing.receive(on: connection, { [weak self] in self?.onFrame?($0) }, ended: { [weak self] in self?.lost(connection) })
            case .failed, .cancelled:
                self.lost(connection)
            default: break
            }
        }
        connection.start(queue: queue)
    }

    /// A lost connection is tried again a moment later while the app is in use.
    private func lost(_ old: NWConnection) {
        guard connection === old else { return }
        old.cancel()
        connection = nil
        onChange?(false)
        guard running, let target else { return }
        queue.asyncAfter(deadline: .now() + 2) { [weak self] in
            guard let self, self.running, self.connection == nil else { return }
            self.connect(target)
        }
    }
}
