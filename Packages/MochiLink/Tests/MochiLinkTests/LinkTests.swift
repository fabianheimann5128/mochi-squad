import Foundation
import Network
import Testing
@testable import MochiLink

@Suite struct LinkTests {
    @Test func pairingTravelsInTheCodeAndNothingElse() throws {
        let pairing = Pairing(name: "Fabians MacBook")
        let back = try #require(Pairing(url: pairing.url))
        #expect(back == pairing && back.secret.count == 32)
        #expect(Pairing(text: " " + pairing.url.absoluteString + "\n") == pairing)
        // Other codes, old versions and short secrets are no pairing.
        #expect(Pairing(text: "https://example.com") == nil)
        #expect(Pairing(text: pairing.url.absoluteString.replacingOccurrences(of: "v=1", with: "v=2")) == nil)
        #expect(Pairing(text: "mochisquad://pair?v=1&mac=\(UUID().uuidString)&k=abc") == nil)
        // The tag is stable and does not contain the secret.
        #expect(pairing.tag == back.tag && pairing.tag.count == 16 && !pairing.url.absoluteString.contains(pairing.tag))
        #expect(Pairing(name: "x").tag != pairing.tag)
    }

    @Test func framesAreSealedOneWayAndOnlyOnce() throws {
        let pairing = Pairing(name: "Mac")
        let mac = Sealer(pairing: pairing, side: .mac), phone = Sealer(pairing: pairing, side: .phone)
        let sealed = try phone.seal(.chat(ChatLine(kind: .user, from: "Alex", text: "Wie weit ist der Shop?")))
        let frame = try mac.open(sealed)
        guard case .chat(let line) = frame.message else { Issue.record("not a chat"); return }
        #expect(line.text == "Wie weit ist der Shop?" && frame.from == .phone)
        // Played back: refused.
        #expect(throws: Sealer.Failure.duplicate) { try mac.open(sealed) }
        // Its own frames, other pairings and changed bytes are refused.
        #expect(throws: Sealer.Failure.damaged) { try phone.open(try phone.seal(.refresh)) }
        #expect(throws: Sealer.Failure.damaged) { try Sealer(pairing: Pairing(name: "Other"), side: .mac).open(try phone.seal(.refresh)) }
        var bent = try phone.seal(.refresh)
        bent[bent.count - 1] ^= 1
        #expect(throws: Sealer.Failure.damaged) { try mac.open(bent) }
        // Too old (a recording kept for later) or claiming to be from the wrong side.
        let old = try phone.seal(Frame(from: .phone, sent: Date().addingTimeInterval(-8 * 86_400), message: .refresh))
        #expect(throws: Sealer.Failure.stale) { try mac.open(old) }
        let fake = try phone.seal(Frame(from: .mac, message: .refresh))
        #expect(throws: Sealer.Failure.wrongSender) { try mac.open(fake) }
    }

    @Test func repeatedHistoryKeepsPendingLinesUntilConfirmed() {
        let first = ChatLine(kind: .user, from: "", text: "Earlier", time: .distantPast)
        let next = ChatLine(kind: .coordinator, from: "Mochi", text: "Later")
        let pending: Set<UUID> = [first.id]
        let merged = ChatLine.merging(history: [next], local: [first], pending: pending)
        #expect(merged == [first, next])
        #expect(ChatLine.merging(history: [first, next, first], local: merged, pending: pending) == merged)
    }

    @Test func everyMessageRoundTrips() throws {
        let pairing = Pairing(name: "Mac")
        let mac = Sealer(pairing: pairing, side: .mac), phone = Sealer(pairing: pairing, side: .phone)
        let snapshot = TeamSnapshot(project: "Shop", coordinator: "Mochi",
                                    members: [.init(id: UUID(), name: "Mira", job: "Research", avatar: "mira", working: true, coordinator: false)],
                                    routines: [.init(id: "ab12cd34", agent: "Mira", summary: "daily at 08:00", task: "News", running: false)])
        let messages: [LinkMessage] = [.welcome(mac: "Mac", owner: "Alex"), .snapshot(snapshot),
                                       .history([ChatLine(kind: .coordinator, from: "Mochi", text: "Hallo")]), .unpair]
        for message in messages { #expect(try phone.open(try mac.seal(message)).message == message) }
        for message: LinkMessage in [.hello(device: "iPhone", app: "1.0"), .refresh, .startRoutine("ab12cd34")] {
            #expect(try mac.open(try phone.seal(message)).message == message)
        }
    }

    /// The direct way: a phone that knows the pairing talks to the Mac; a stranger is cut off.
    @Test func directConnectionCarriesOnlyGenuineFrames() async throws {
        let pairing = Pairing(name: "Mac")
        let server = LocalServer(tag: pairing.tag)
        let mac = Sealer(pairing: pairing, side: .mac)
        let received = Received()
        server.onFrame = { data in
            guard let frame = try? mac.open(data) else { return false }
            received.add(frame.message)
            return true
        }
        try server.start(announce: false)
        try await wait { server.port != nil }
        let port = try #require(server.port)
        let endpoint = NWEndpoint.hostPort(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: port)!)

        let client = LocalClient(tag: pairing.tag)
        let phone = Sealer(pairing: pairing, side: .phone)
        let replies = Received()
        client.onFrame = { data in
            guard let frame = try? phone.open(data) else { return false }
            replies.add(frame.message)
            return true
        }
        client.start(endpoint: endpoint)
        try await wait { client.open }
        // Open, but the Mac has not proved itself yet: not connected, and a frame written now does not count as sent.
        #expect(!client.connected)
        #expect(!client.send(try phone.seal(.hello(device: "iPhone", app: "1.0"))))
        try await wait { server.connected }
        #expect(received.all == [.hello(device: "iPhone", app: "1.0")])
        #expect(server.send(try mac.seal(.welcome(mac: "Mac", owner: "Alex"))))
        try await wait { !replies.all.isEmpty }
        #expect(replies.all == [.welcome(mac: "Mac", owner: "Alex")])
        try await wait { client.connected }
        #expect(client.send(try phone.seal(.refresh)))

        // A stranger with another key is dropped and never counts as connected.
        let stranger = LocalClient(tag: pairing.tag)
        stranger.start(endpoint: endpoint)
        try await wait { stranger.open }
        stranger.send(try Sealer(pairing: Pairing(name: "Other"), side: .phone).seal(.refresh))
        try await wait { !stranger.open }
        #expect(!stranger.connected)
        #expect(received.all == [.hello(device: "iPhone", app: "1.0"), .refresh])
        stranger.stop(); client.stop(); server.stop()
    }

    /// Something that accepts connections but never speaks with the pairing's key is no Mac: the phone does not show
    /// "same Wi-Fi", does not count what it writes there as sent, and drops the connection after a while.
    @Test func anOpenPortIsNoMacUntilItProvesThePairing() async throws {
        let listener = try NWListener(using: .tcp)
        let silent = Received()
        listener.newConnectionHandler = { connection in
            connection.start(queue: .global())
            silent.add(.refresh)
        }
        let ready = Received()
        listener.stateUpdateHandler = { if case .ready = $0 { ready.add(.refresh) } }
        listener.start(queue: .global())
        try await wait { !ready.all.isEmpty }
        defer { listener.cancel() }
        let endpoint = NWEndpoint.hostPort(host: "127.0.0.1", port: try #require(listener.port))
        let pairing = Pairing(name: "Mac")
        let client = LocalClient(tag: pairing.tag, confirmWithin: 1)
        let changes = Received()
        client.onChange = { up in if up { changes.add(.refresh) } }
        client.onFrame = { _ in false }
        client.start(endpoint: endpoint)
        try await wait { client.open }
        #expect(!client.connected)
        #expect(!client.send(try Sealer(pairing: pairing, side: .phone).seal(.hello(device: "iPhone", app: "1.0"))))
        // No genuine frame within the time: dropped (and tried again later); it never counted as connected.
        try await wait { !client.open }
        #expect(changes.all.isEmpty && !silent.all.isEmpty)
        client.stop()
    }

    @Test func linkWithoutICloudWorksDirectly() async throws {
        let pairing = Pairing(name: "Mac")
        let mac = LinkChannel(pairing: pairing, side: .mac, useCloud: false)
        #expect(!mac.usesCloud)
        // Nobody connected and no iCloud: the message cannot go anywhere, and says so.
        #expect(try await mac.send(.refresh) == false)
    }

    private func wait(_ condition: @escaping () -> Bool) async throws {
        for _ in 0..<100 where !condition() { try await Task.sleep(for: .milliseconds(50)) }
        #expect(condition())
    }
}

final class Received: @unchecked Sendable {
    private let lock = NSLock()
    private var messages = [LinkMessage]()
    func add(_ message: LinkMessage) { lock.lock(); messages.append(message); lock.unlock() }
    var all: [LinkMessage] { lock.lock(); defer { lock.unlock() }; return messages }

    @Test func questionsAnswersAndRoutinesTravelSealed() throws {
        let pairing = Pairing(name: "Mac")
        let mac = Sealer(pairing: pairing, side: .mac), phone = Sealer(pairing: pairing, side: .phone)
        let approval = Approval(id: "a1b2", agent: "Otto", avatar: "mochi:x", permission: true, context: "npm test",
                                options: [.init(key: "1", title: "Allow", allow: true), .init(key: "3", title: "Deny", detail: "No, and tell Claude", allow: false)])
        let sent = try phone.open(try mac.seal(.approvals([approval])))
        guard case .approvals(let list, _) = sent.message else { Issue.record("not approvals"); return }
        #expect(list == [approval] && list[0].allowOption?.key == "1" && list[0].denyOption?.key == "3")
        let answer = try mac.open(try phone.seal(.answer(approval: "a1b2", option: "1")))
        #expect(answer.message == .answer(approval: "a1b2", option: "1"))
        let routine = try mac.open(try phone.seal(.saveRoutine(task: "Report", hour: 8, minute: 30, days: [1, 5])))
        #expect(routine.message == .saveRoutine(task: "Report", hour: 8, minute: 30, days: [1, 5]))
        // A routine names the squad it was made for; a receipt confirms a message.
        let named = try mac.open(try phone.seal(.saveRoutine(task: "Report", hour: 8, minute: 30, days: [], squad: "Shop")))
        #expect(named.message == .saveRoutine(task: "Report", hour: 8, minute: 30, days: [], squad: "Shop"))
        let id = UUID()
        #expect(try phone.open(try mac.seal(.receipt(chat: id, read: true))).message == .receipt(chat: id, read: true))
        // An older phone's routine, without a squad, still reads.
        let old = #"{"saveRoutine":{"task":"Report","hour":8,"minute":30,"days":[1]}}"#
        #expect(try JSONDecoder().decode(LinkMessage.self, from: Data(old.utf8)) == .saveRoutine(task: "Report", hour: 8, minute: 30, days: [1]))
        // Long questions are cut, so a frame stays small, and say so: the phone then does not offer to decide on them.
        let long = Approval(id: "x", agent: "A", avatar: "", permission: false, context: String(repeating: "a", count: 9000), options: [])
        #expect(long.context.count == Approval.maxContext && long.shortened == true && !long.complete)
        let whole = Approval(id: "y", agent: "A", avatar: "", permission: false, context: String(repeating: "a", count: 2500), options: [])
        #expect(whole.context.count == 2500 && whole.complete)
        // An older Mac cut at 2,000 characters without saying so: such a question counts as shortened.
        let older = #"{"id":"z","agent":"A","avatar":"","permission":true,"context":"\#(String(repeating: "b", count: 2000))","options":[],"time":0}"#
        let decoded = try JSONDecoder().decode(Approval.self, from: Data(older.utf8))
        #expect(decoded.shortened == nil && !decoded.complete)
    }

    /// Newer fields are optional both ways: a Mac or phone of the previous version reads them and is read.
    @Test func newerFieldsKeepOlderPeersReading() throws {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .millisecondsSince1970
        let welcome = try decoder.decode(LinkMessage.self, from: Data(#"{"welcome":{"mac":"Mac","owner":"Alex"}}"#.utf8))
        #expect(welcome == .welcome(mac: "Mac", owner: "Alex", inbox: nil))
        let receipt = try decoder.decode(LinkMessage.self, from: Data(#"{"receipt":{"chat":"9A6B1C52-4D3E-4F5A-8B7C-1D2E3F4A5B6C","read":true}}"#.utf8))
        #expect(receipt == .receipt(chat: UUID(uuidString: "9A6B1C52-4D3E-4F5A-8B7C-1D2E3F4A5B6C")!, read: true, refused: nil))
        let line = try decoder.decode(ChatLine.self, from: Data(#"{"id":"9A6B1C52-4D3E-4F5A-8B7C-1D2E3F4A5B6C","kind":"user","from":"","text":"Hi","time":0}"#.utf8))
        #expect(line.squad == nil && line.text == "Hi")
        let team = try decoder.decode(TeamSnapshot.self, from: Data(#"{"project":"Shop","coordinator":"Mochi","members":[],"routines":[],"time":0}"#.utf8))
        #expect(team.squad == nil)
        // The new fields travel and come back.
        let pairing = Pairing(name: "Mac")
        let mac = Sealer(pairing: pairing, side: .mac), phone = Sealer(pairing: pairing, side: .phone)
        let bound = ChatLine(kind: .user, from: "", text: "Report", squad: SquadID.of(path: "/tmp/A/Shop"))
        #expect(try mac.open(try phone.seal(.chat(bound))).message == .chat(bound))
        let save = LinkMessage.saveRoutine(task: "Report", hour: 8, minute: 0, days: [], squad: "Shop", squadID: bound.squad)
        #expect(try mac.open(try phone.seal(save)).message == save)
        #expect(try phone.open(try mac.seal(.welcome(mac: "Mac", owner: "Alex", inbox: true))).message == .welcome(mac: "Mac", owner: "Alex", inbox: true))
        // Two squads with the same folder name have different ids; the same folder always the same one.
        #expect(SquadID.of(path: "/tmp/A/Shop") != SquadID.of(path: "/tmp/B/Shop"))
        #expect(SquadID.of(path: "/tmp/A/Shop") == SquadID.of(path: "/tmp/A/./Shop"))
    }

    @Test func spokenTextKeepsOnlyTheWords() {
        #expect(SpokenText.plain("**Fertig.** Siehe [den Bericht](https://x.y/z) und https://a.b/c\n```\ncode\n```\n- Punkt") == "Fertig. Siehe den Bericht und - Punkt")
        #expect(SpokenText.plain("   ") == "")
    }
}
