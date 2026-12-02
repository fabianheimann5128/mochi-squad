import Foundation
import Network
import Testing
@testable import MochiLink

/// The direct way and bad input: what reaches the apps from the network or a scanned code.
@Suite struct DirectLinkTests {
    // MARK: Bad input

    /// Whatever arrives (from the network, from iCloud, from a scanned code), nothing crashes and nothing passes.
    @Test func randomAndBentInputNeverCrashesAndNeverPasses() throws {
        var random = SystemRandomNumberGenerator()
        let pairing = Pairing(name: "Mac")
        let mac = Sealer(pairing: pairing, side: .mac), phone = Sealer(pairing: pairing, side: .phone)
        for _ in 0..<3000 {
            let count = Int.random(in: 0..<300, using: &random)
            let bytes = Data((0..<count).map { _ in UInt8.random(in: 0...255, using: &random) })
            #expect(throws: (any Error).self) { try mac.open(bytes) }
            #expect(throws: (any Error).self) { try mac.open(Data([1]) + bytes) }
        }
        let genuine = try phone.seal(.chat(ChatLine(kind: .user, from: "", text: "Hallo")))
        for _ in 0..<2000 {
            var bent = genuine
            let flips = Int.random(in: 1...4, using: &random)
            for _ in 0..<flips { bent[Int.random(in: 0..<bent.count, using: &random)] ^= UInt8.random(in: 1...255, using: &random) }
            // Two flips of the same byte by the same value cancel out: that is the genuine frame again, which opens.
            if bent != genuine { #expect(throws: (any Error).self) { try mac.open(bent) } }
            #expect(throws: (any Error).self) { try mac.open(Data(genuine.prefix(Int.random(in: 0..<genuine.count, using: &random)))) }
        }
        #expect(throws: (any Error).self) { try mac.open(Data(count: Sealer.maxFrame + 1)) }
        // Codes: anything that is not a whole, current code is no pairing.
        let url = pairing.url.absoluteString
        for _ in 0..<3000 {
            var text = Array(url)
            for _ in 0..<Int.random(in: 1...6, using: &random) {
                let index = Int.random(in: 0..<text.count, using: &random)
                switch Int.random(in: 0...2, using: &random) {
                case 0: text.remove(at: index)
                case 1: text.insert(Character(UnicodeScalar(UInt8.random(in: 32...126, using: &random))), at: index)
                default: text[index] = Character(UnicodeScalar(UInt8.random(in: 32...126, using: &random)))
                }
            }
            if let found = Pairing(text: String(text)) { #expect(found.secret.count == 32 && found.name.count <= 60) }
        }
        #expect(Pairing(text: "") == nil && Pairing(text: "mochisquad://pair") == nil)
        #expect(Pairing(text: "mochisquad://pair?v=1&mac=\(UUID().uuidString)&k=\(String(repeating: "A", count: 43))&n=\(String(repeating: "N", count: 500))")?.name.count == 60)
    }

    /// Bytes that are no frames on the direct way: the stranger is cut off, the Mac keeps listening for the phone.
    @Test func garbageOnTheDirectWayClosesOnlyThatConnection() async throws {
        let pairing = Pairing(name: "Mac")
        let server = LocalServer(tag: pairing.tag)
        let mac = Sealer(pairing: pairing, side: .mac)
        let received = Collected()
        server.onFrame = { data in
            guard let frame = try? mac.open(data) else { return false }
            received.add(.mac, frame.message)
            return true
        }
        try server.start(announce: false)
        defer { server.stop() }
        try await wait { server.port != nil }
        let port = NWEndpoint.Port(rawValue: try #require(server.port))!
        for garbage in [Data([0, 0, 0, 0]), Data([0xFF, 0xFF, 0xFF, 0xFF, 1, 2, 3]), Data([0, 0, 0, 5, 1, 2, 3, 4, 5]), Data([0, 0, 0, 64]) + Data((0..<64).map { UInt8($0) })] {
            let closed = Flag()
            let stranger = NWConnection(host: "127.0.0.1", port: port, using: .tcp)
            stranger.stateUpdateHandler = { state in
                if case .ready = state { stranger.send(content: garbage, completion: .contentProcessed { _ in }) }
            }
            stranger.start(queue: .global())
            func readUntilClosed() {
                stranger.receive(minimumIncompleteLength: 1, maximumLength: 64) { _, _, complete, error in
                    if complete || error != nil { closed.set() } else { readUntilClosed() }
                }
            }
            readUntilClosed()
            try await wait { closed.value }
            stranger.cancel()
        }
        #expect(!server.connected && received.mac.isEmpty)
        // The real phone still gets in.
        let client = LocalClient(tag: pairing.tag)
        let phone = Sealer(pairing: pairing, side: .phone)
        client.onFrame = { (try? phone.open($0)) != nil }
        client.start(endpoint: .hostPort(host: "127.0.0.1", port: port))
        defer { client.stop() }
        try await wait { client.open }
        _ = client.send(try phone.seal(.hello(device: "iPhone", app: "1.0", binds: true)))
        try await wait { server.connected }
    }

    @Test func theDirectWayNoticesALostPeerWithinSeconds() {
        let parameters = LocalTCP.parameters()
        let tcp = parameters.defaultProtocolStack.transportProtocol as? NWProtocolTCP.Options
        #expect(tcp?.noDelay == true && tcp?.enableKeepalive == true && tcp?.connectionDropTime == LocalTCP.dropAfter)
        // Idle, then a few probes: a vanished peer is noticed in about ten seconds, not minutes.
        #expect(LocalTCP.keepaliveIdle + LocalTCP.keepaliveInterval * LocalTCP.keepaliveCount <= 12)
        #expect(parameters.includePeerToPeer)
    }

    // MARK: Speed

    /// Round trip over the direct way on this machine, and the cost of sealing: printed for the report.
    @Test func directRoundTripIsFast() async throws {
        let pairing = Pairing(name: "Mac")
        let server = LocalServer(tag: pairing.tag)
        let macSealer = Sealer(pairing: pairing, side: .mac), phoneSealer = Sealer(pairing: pairing, side: .phone)
        let echo = Collected()
        server.onFrame = { data in
            guard let frame = try? macSealer.open(data) else { return false }
            // Answered off the server's own queue, as the app does (its answers come from the main queue).
            if case .chat(let line) = frame.message {
                DispatchQueue.global().async { _ = server.send(try! macSealer.seal(.receipt(chat: line.id, read: false))) }
            }
            return true
        }
        try server.start(announce: false)
        defer { server.stop() }
        try await wait { server.port != nil }
        let client = LocalClient(tag: pairing.tag)
        client.onFrame = { data in
            guard let frame = try? phoneSealer.open(data) else { return false }
            echo.add(.phone, frame.message)
            return true
        }
        client.start(endpoint: .hostPort(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: server.port!)!))
        defer { client.stop() }
        try await wait { client.open }
        _ = client.send(try phoneSealer.seal(.hello(device: "iPhone", app: "1.0", binds: true)))
        try await wait { server.connected }
        _ = server.send(try macSealer.seal(.refresh))
        try await wait { client.connected }
        var times = [Double]()
        for index in 0..<50 {
            let before = echo.phone.count
            let start = Date()
            #expect(client.send(try phoneSealer.seal(.chat(ChatLine(kind: .user, from: "", text: "ping \(index)")))))
            // Looked at every half millisecond, so the wait itself does not round the time up.
            for _ in 0..<4000 where echo.phone.count == before { try await Task.sleep(for: .microseconds(500)) }
            #expect(echo.phone.count > before)
            times.append(Date().timeIntervalSince(start) * 1000)
        }
        times.sort()
        let median = times[times.count / 2]
        let sealStart = Date()
        let line = ChatLine(kind: .coordinator, from: "Mochi", text: String(repeating: "Antwort ", count: 250))
        for _ in 0..<1000 { _ = try macSealer.seal(.chat(line)) }
        let seal = Date().timeIntervalSince(sealStart) // ms per frame = seal (s) * 1000 / 1000
        print("MEASURE direct round trip median \(String(format: "%.2f", median)) ms, p90 \(String(format: "%.2f", times[times.count * 9 / 10])) ms; seal 2 KB frame \(String(format: "%.3f", seal)) ms")
        #expect(median < 50)
    }

    private func wait(_ condition: @escaping () -> Bool) async throws {
        for _ in 0..<200 where !condition() { try await Task.sleep(for: .milliseconds(25)) }
        #expect(condition())
    }
}
