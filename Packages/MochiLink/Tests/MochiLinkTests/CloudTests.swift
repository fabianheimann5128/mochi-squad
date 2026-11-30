import Foundation
import Network
import Testing
@testable import MochiLink

/// The iCloud way, on an in-memory stand-in for CloudKit: what the apps rely on away from home.
@Suite struct CloudTests {
    private func pair(_ cloud: MemoryCloud, pairing: Pairing = Pairing(name: "Mac")) -> (mac: LinkChannel, phone: LinkChannel, got: Collected) {
        let mac = LinkChannel(pairing: pairing, side: .mac, useCloud: true, cloudBackend: cloud)
        let phone = LinkChannel(pairing: pairing, side: .phone, useCloud: true, cloudBackend: cloud)
        let got = Collected()
        mac.onMessage = { got.add(.mac, $0.message) }
        phone.onMessage = { got.add(.phone, $0.message) }
        return (mac, phone, got)
    }

    private func chat(_ text: String) -> LinkMessage { .chat(ChatLine(kind: .user, from: "", text: text)) }

    @Test func messagesTravelThroughICloudInOrderAndAreDeletedOnceRead() async throws {
        let cloud = MemoryCloud()
        let (mac, phone, got) = pair(cloud)
        for index in 1...5 { #expect(try await phone.send(chat("m\(index)"))) }
        #expect(cloud.count == 5)
        // The phone does not take its own frames.
        await phone.fetch()
        #expect(cloud.count == 5)
        await mac.fetch()
        try await wait { got.mac.count == 5 }
        #expect(got.mac == (1...5).map { "m\($0)" })
        #expect(cloud.count == 0)
        // An answer goes the other way.
        #expect(try await mac.send(.snapshot(TeamSnapshot(project: "Shop", coordinator: "Mochi", members: [], routines: []))))
        await phone.fetch()
        try await wait { got.phone.count == 1 }
        #expect(cloud.count == 0)
    }

    @Test func aFrameStoredTwiceArrivesOnce() async throws {
        let cloud = MemoryCloud()
        let (mac, phone, got) = pair(cloud)
        #expect(try await phone.send(chat("once")))
        let stored = try #require(cloud.frames.first)
        cloud.insert(CloudFrame(tag: stored.tag, to: stored.to, payload: stored.payload, created: Date()))
        await mac.fetch()
        try await Task.sleep(for: .milliseconds(200))
        #expect(got.mac == ["once"])
        #expect(cloud.count == 0)
    }

    @Test func manyChangesArePagedAndNoneIsLost() async throws {
        let cloud = MemoryCloud()
        cloud.pageSize = 2
        let (mac, phone, got) = pair(cloud)
        for index in 1...7 { #expect(try await phone.send(chat("p\(index)"))) }
        await mac.fetch()
        try await wait { got.mac.count == 7 }
        #expect(got.mac == (1...7).map { "p\($0)" })
    }

    @Test func framesNobodyReadsExpireInsteadOfFillingICloud() async throws {
        let cloud = MemoryCloud()
        let (mac, _, got) = pair(cloud)
        let old = Date().addingTimeInterval(-(CloudLink.expireAfter + 3600))
        // Left by a pairing that ended, and one for a Mac that never read iCloud.
        cloud.insert(CloudFrame(tag: "0123456789abcdef", to: "mac", payload: Data([1, 2]), created: old))
        cloud.insert(CloudFrame(tag: "fedcba9876543210", to: "phone", payload: Data([3]), created: old))
        // Young frames of another pairing stay: it may still be read.
        cloud.insert(CloudFrame(tag: "fedcba9876543210", to: "phone", payload: Data([4]), created: Date()))
        await mac.fetch()
        #expect(cloud.count == 1 && cloud.frames.first?.payload == Data([4]))
        #expect(got.mac.isEmpty)
    }

    @Test func anExpiredTokenReadsTheZoneAgain() async throws {
        let cloud = MemoryCloud()
        let (mac, phone, got) = pair(cloud)
        var tokens = [Data?]()
        mac.onTokenChange = { tokens.append($0) }
        #expect(try await phone.send(chat("after expiry")))
        cloud.failChanges = [.tokenExpired]
        await mac.fetch()
        try await wait { got.mac == ["after expiry"] }
        #expect(tokens.first == .some(nil))
    }

    @Test func passingProblemsAreTriedAgainAndLastingOnesAreReported() async throws {
        let cloud = MemoryCloud()
        let (mac, phone, _) = pair(cloud)
        let problems = Problems()
        phone.onCloudProblem = { problems.add($0) }
        // Busy, then fine: one more try stores it.
        cloud.failSave = [.temporary(retryAfter: 0.01)]
        #expect(try await phone.send(chat("busy")))
        #expect(cloud.saves == 1)
        // Storage full: not sent, and the app learns why.
        cloud.failSave = [.full]
        #expect(try await phone.send(chat("full")) == false)
        try await wait { problems.all.contains(.full) }
        // Signed out: not sent; signed in again: works again (the zone is made anew in the new account).
        cloud.account = false
        #expect(try await phone.send(chat("signed out")) == false)
        try await wait { problems.all.contains(.noAccount) }
        cloud.account = true
        #expect(try await phone.send(chat("back")))
        try await wait { problems.all.last == .some(nil) }
        _ = mac
    }

    @Test func aDeletedZoneIsMadeAgain() async throws {
        let cloud = MemoryCloud()
        let (mac, phone, got) = pair(cloud)
        cloud.failSave = [.zoneGone]
        #expect(try await phone.send(chat("zone")))
        cloud.failChanges = [.zoneGone]
        await mac.fetch()
        try await wait { got.mac == ["zone"] }
    }

    @Test func aLongHistoryGoesWithItsLatestLinesThatFit() async throws {
        let cloud = MemoryCloud()
        let (mac, _, _) = pair(cloud)
        let lines = (0..<200).map { ChatLine(kind: .coordinator, from: "Mochi", text: "\($0) " + String(repeating: "x", count: 5000)) }
        let fitted = ChatLine.fitting(lines, budget: LinkChannel.historyBudget)
        #expect(!fitted.isEmpty && fitted.count < lines.count && fitted.last == lines.last)
        #expect(Array(lines.suffix(fitted.count)) == fitted)
        #expect(ChatLine.fitting(Array(lines.prefix(3)), budget: LinkChannel.historyBudget).count == 3)
        // Unfitted it would not be sealed at all (larger than a frame); fitted, it goes through iCloud.
        #expect(try await mac.send(.history(lines)))
        let stored = try #require(cloud.frames.first)
        #expect(stored.payload.count <= CloudLink.maxPayload)
        // A single frame larger than a record is refused, not half stored.
        let link = CloudLink(tag: "t", side: .phone, backend: cloud)
        await #expect(throws: CloudProblem.tooLarge) { try await link.send(Data(count: CloudLink.maxPayload + 1)) }
    }

    @Test func endingThePairingClearsOnlyItsOwnFrames() async throws {
        let cloud = MemoryCloud()
        let (_, phone, _) = pair(cloud)
        #expect(try await phone.send(chat("mine")))
        cloud.insert(CloudFrame(tag: "fedcba9876543210", to: "mac", payload: Data([9]), created: Date()))
        await phone.clear()
        #expect(cloud.count == 1 && cloud.frames.first?.tag == "fedcba9876543210")
    }

    @Test func theMacSaysWhetherItReadsICloud() throws {
        let pairing = Pairing(name: "Mac")
        let mac = Sealer(pairing: pairing, side: .mac), phone = Sealer(pairing: pairing, side: .phone)
        let welcome = LinkMessage.welcome(mac: "Mac", owner: "Alex", inbox: true, cloud: false)
        #expect(try phone.open(try mac.seal(welcome)).message == welcome)
        let decoder = JSONDecoder()
        let older = try decoder.decode(LinkMessage.self, from: Data(#"{"welcome":{"mac":"Mac","owner":"Alex","inbox":true}}"#.utf8))
        #expect(older == .welcome(mac: "Mac", owner: "Alex", inbox: true, cloud: nil))
    }

    private func wait(_ condition: @escaping () -> Bool) async throws {
        for _ in 0..<200 where !condition() { try await Task.sleep(for: .milliseconds(25)) }
        #expect(condition())
    }
}

final class Collected: @unchecked Sendable {
    private let lock = NSLock()
    private var byMac = [LinkMessage](), byPhone = [LinkMessage]()
    func add(_ side: LinkSide, _ message: LinkMessage) { lock.withLock { side == .mac ? byMac.append(message) : byPhone.append(message) } }
    /// The texts of the chat lines the Mac received.
    var mac: [String] { lock.withLock { byMac.compactMap { if case .chat(let line) = $0 { return line.text }; return nil } } }
    var phone: [LinkMessage] { lock.withLock { byPhone } }
}

final class Problems: @unchecked Sendable {
    private let lock = NSLock()
    private var items = [CloudProblem?]()
    func add(_ problem: CloudProblem?) { lock.withLock { items.append(problem) } }
    var all: [CloudProblem?] { lock.withLock { items } }
}

final class Flag: @unchecked Sendable {
    private let lock = NSLock()
    private var on = false
    func set() { lock.withLock { on = true } }
    var value: Bool { lock.withLock { on } }
}
