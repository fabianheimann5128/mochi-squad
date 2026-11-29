import Foundation
import Network
import Testing
@testable import MochiLink

/// The link's part of the fixes after the review of 29 November (I04, I05, I09, I10, I13, I14, I16, I18): the rules
/// are checked on the original types, with made-up messages and a local connection only.
@Suite struct ReviewFixTests {
    private let en: PromptWording.Translate = { en, _ in en }
    private let de: PromptWording.Translate = { _, de in de }

    // MARK: I14 · lists of the same millisecond

    @Test func twoListsOfTheSameMillisecondAreOrderedBySealing() throws {
        let pairing = Pairing(name: "Mac")
        let mac = Sealer(pairing: pairing, side: .mac), phone = Sealer(pairing: pairing, side: .phone)
        let first = try phone.open(try mac.seal(.approvals([])))
        let second = try phone.open(try mac.seal(.refresh))
        #expect(first.seq != nil && second.seq! > first.seq!)
        let time = Date()
        var fresh = Freshness()
        // The newer list (sealed later) came first, the older one of the same millisecond after it: refused.
        let newer = fresh.accept("approvals", sent: time, seq: 8)
        let older = fresh.accept("approvals", sent: time, seq: 7)
        let later = fresh.accept("approvals", sent: time, seq: 9)
        #expect(newer && !older && later)
        // Older Macs send no order: as before, both count.
        var old = Freshness()
        let one = old.accept("snapshot", sent: time), two = old.accept("snapshot", sent: time)
        #expect(one && two)
        // A state saved by the previous version (without an order) still reads.
        let saved = try JSONDecoder().decode(Freshness.self, from: Data(#"{"latest":{}}"#.utf8))
        #expect(saved.order == nil)
        // A frame of an older app (no seq) still reads.
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .millisecondsSince1970
        let frame = try decoder.decode(Frame.self, from: Data(#"{"id":"9A6B1C52-4D3E-4F5A-8B7C-1D2E3F4A5B6C","from":"mac","sent":0,"message":{"refresh":{}}}"#.utf8))
        #expect(frame.seq == nil && frame.message == .refresh)
    }

    // MARK: I10 · "try again" after half an hour

    @Test func tryingAgainByHandCountsAsYoungAgain() {
        let now = Date()
        let line = ChatLine(kind: .user, from: "", text: "Report", time: now.addingTimeInterval(-31 * 60))
        var box = Outbox(pending: [line.id])
        #expect(box.state(of: line, now: now) == .failed)
        box.retried(line.id, at: now)
        box.sent(line.id, ok: true)
        // Sent again just now: "Sending …", and a new connection takes it up again; the bubble keeps its time.
        #expect(box.state(of: line, now: now) == .sending)
        #expect(box.toResend([line], now: now, inbox: true).map(\.id) == [line.id])
        #expect(box.nextChange([line], now: now) == now.addingTimeInterval(Outbox.resendWindow + 1))
        #expect(box.state(of: line, now: now.addingTimeInterval(31 * 60)) == .failed)
        // Saved by the previous version (without the newer fields): still reads.
        var fields = (try? JSONSerialization.jsonObject(with: JSONEncoder().encode(box))) as? [String: Any] ?? [:]
        fields["lost"] = nil; fields["attempted"] = nil
        let old = try? JSONDecoder().decode(Outbox.self, from: JSONSerialization.data(withJSONObject: fields))
        #expect(old?.attempted.isEmpty == true && old?.lost.isEmpty == true && old?.pending == [line.id])
    }

    // MARK: I09 · a message the Mac could not pass on

    @Test func aMessageTheMacCouldNotPassOnSaysSo() throws {
        let now = Date()
        let line = ChatLine(kind: .user, from: "", text: "Report", time: now)
        var box = Outbox(pending: [line.id])
        box.receipt(line.id, read: false, failed: true, at: now)
        #expect(box.state(of: line, now: now) == .lost)
        #expect(box.toResend([line], now: now, inbox: true).isEmpty)
        #expect(!box.thinking(lines: [line], questionsWait: false, coordinatorWorking: false, heard: nil, now: now))
        // A later "read" (the coordinator took it up after all) wins.
        box.receipt(line.id, read: true, at: now)
        #expect(box.state(of: line, now: now) == .read(now))
        // On the wire: optional both ways.
        let pairing = Pairing(name: "Mac")
        let mac = Sealer(pairing: pairing, side: .mac), phone = Sealer(pairing: pairing, side: .phone)
        let receipt = LinkMessage.receipt(chat: line.id, read: false, failed: true)
        #expect(try phone.open(try mac.seal(receipt)).message == receipt)
        let decoder = JSONDecoder()
        let older = try decoder.decode(LinkMessage.self, from: Data(#"{"receipt":{"chat":"9A6B1C52-4D3E-4F5A-8B7C-1D2E3F4A5B6C","read":false}}"#.utf8))
        #expect(older == .receipt(chat: UUID(uuidString: "9A6B1C52-4D3E-4F5A-8B7C-1D2E3F4A5B6C")!, read: false, refused: nil, failed: nil))
        // An older Mac's list of questions and an older phone's hello still read.
        #expect(try decoder.decode(LinkMessage.self, from: Data(#"{"approvals":{"_0":[]}}"#.utf8)) == .approvals([], refused: nil))
        #expect(try decoder.decode(LinkMessage.self, from: Data(#"{"hello":{"device":"iPhone","app":"1.0"}}"#.utf8)) == .hello(device: "iPhone", app: "1.0", binds: nil))
        let refused = LinkMessage.approvals([], refused: ["a1"])
        #expect(try phone.open(try mac.seal(refused)).message == refused)
    }

    // MARK: I13 · how long a permission holds

    @Test func onlyAClearSessionScopeIsCalledOneForThisSession() {
        #expect(PromptWording.approvalRole("Yes, allow all edits during this session (shift+tab)")?.role == .allowForSession)
        // A lasting or unknown scope keeps the program's words as the label.
        #expect(PromptWording.approvalRole("Yes, allow all future runs of this check") == nil)
        #expect(PromptWording.approvalRole("Yes, and allow example.com from now on") == nil)
        #expect(PromptWording.approvalRole("Yes, always") == nil)
        #expect(PromptWording.approvalRole("Yes, remember this for every project") == nil)
        // The everyday answers keep their meaning.
        #expect(PromptWording.approvalRole("Yes")! == (.allow, false))
        #expect(PromptWording.approvalRole("Yes, proceed (y)")?.role == .allow)
        #expect(PromptWording.approvalRole("Yes, install it")?.role == .allow)
        #expect(PromptWording.approvalRole("Yes, and don't ask again for npm commands")?.role == .allowAndDontAsk)
        #expect(PromptWording.approvalRole("No, and tell Claude what to do differently (esc)")?.role == .deny)
        // An older Mac sends the session role for a lasting permission: the phone shows the program's words.
        let old = Approval.Option(key: "2", title: "Always allow for this session", detail: "Yes, allow all future runs of this check",
                                  role: AnswerRole.allowForSession.rawValue)
        #expect(old.label(en) == "Yes, allow all future runs of this check")
        let right = Approval.Option(key: "2", title: "x", detail: "Yes, allow all edits during this session", role: AnswerRole.allowForSession.rawValue)
        #expect(right.label(de) == "Für diese Sitzung immer erlauben")
    }

    // MARK: I04, I05 · nothing decided on a part

    @Test func aQuestionWithoutItsStartOrWithACutFolderIsNotComplete() {
        let cut = Approval(id: "a", agent: "Otto", avatar: "", permission: true, context: "step 7\nstep 8", options: [], shortened: true)
        #expect(!cut.complete)
        let path = "/tmp/" + String(repeating: "a/", count: 600) + "Shop"
        let folder = Approval(id: "b", agent: "Otto", avatar: "", permission: true, context: "", options: [], folder: path, kind: "folder")
        #expect(folder.folder?.count == Approval.maxFolder && !folder.complete)
        let short = Approval(id: "c", agent: "Otto", avatar: "", permission: true, context: "", options: [], folder: "/tmp/A/Shop", kind: "folder")
        #expect(short.complete)
    }

    // MARK: I16 · nothing but the hello before the Mac proved itself

    @Test func onlyTheHelloIsWrittenBeforeTheMacProvesItself() async throws {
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
        let endpoint = NWEndpoint.hostPort(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: server.port!)!)
        let client = LocalClient(tag: pairing.tag)
        let phone = Sealer(pairing: pairing, side: .phone)
        client.onFrame = { (try? phone.open($0)) != nil }
        client.start(endpoint: endpoint)
        try await wait { client.open }
        // A message before the proof is not written: "false" means it really went nowhere.
        #expect(!client.send(try phone.seal(.chat(ChatLine(kind: .user, from: "", text: "#report"))), beforeProof: false))
        #expect(!client.send(try phone.seal(.hello(device: "iPhone", app: "1.0", binds: true))))
        try await wait { server.connected }
        try await Task.sleep(for: .milliseconds(200))
        #expect(received.all == [.hello(device: "iPhone", app: "1.0", binds: true)])
        #expect(LinkMessage.hello(device: "", app: "").introduces && !LinkMessage.refresh.introduces)
        client.stop(); server.stop()
    }

    // MARK: I18 · the app's own notices in the phone's language

    @Test func noticesAndSuggestionsAreWordedByTheReceiver() throws {
        let word = NoticeWord(.answeredFromPhone, ["Otto", "Erlauben", AnswerRole.allow.rawValue])
        #expect(NoticeWording.text(word, en) == "📱 Otto: “Allow” from the iPhone")
        #expect(NoticeWording.text(word, de) == "📱 Otto: „Erlauben“ vom iPhone")
        let line = ChatLine(kind: .notice, from: "", text: "📱 Otto: „Erlauben“ vom iPhone", word: word)
        #expect(line.shown(en) == "📱 Otto: “Allow” from the iPhone")
        // A key a phone does not know, or missing values: the Mac's sentence.
        let unknown = ChatLine(kind: .notice, from: "", text: "Mac sentence", word: NoticeWord(.signInFirst))
        #expect(unknown.shown(en) == "Mac sentence")
        #expect(NoticeKey.allCases.allSatisfy { NoticeWording.text(NoticeWord($0, ["a", "b", "c"]), de) != nil })
        // The line travels with its word; an older line without one still reads.
        let pairing = Pairing(name: "Mac")
        let mac = Sealer(pairing: pairing, side: .mac), phone = Sealer(pairing: pairing, side: .phone)
        #expect(try phone.open(try mac.seal(.chat(line))).message == .chat(line))
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .millisecondsSince1970
        let older = try decoder.decode(ChatLine.self, from: Data(#"{"id":"9A6B1C52-4D3E-4F5A-8B7C-1D2E3F4A5B6C","kind":"notice","from":"","text":"Hi","time":0}"#.utf8))
        #expect(older.word == nil && older.shown(en) == "Hi")
        // A suggestion is framed in the phone's language, its task word for word.
        let parts = IdeaParts(squad: "Shop", text: "Why it helps.", agent: "Otto", task: "Run the tests.")
        let idea = Approval(id: "idea-1", agent: "Mochi", avatar: "", permission: false, context: parts.context(de), options: [], idea: true,
                            ideaParts: parts)
        #expect(idea.shownContext(en) == "Squad: Shop\n\nWhy it helps.\n\nTask for Otto:\nRun the tests.")
        #expect(idea.shownContext(de) == idea.context)
        let plain = Approval(id: "x", agent: "Otto", avatar: "", permission: true, context: "npm test", options: [], ideaParts: parts)
        #expect(plain.ideaParts == nil && plain.shownContext(en) == "npm test")
    }

    private func wait(_ condition: @escaping () -> Bool) async throws {
        for _ in 0..<100 where !condition() { try await Task.sleep(for: .milliseconds(50)) }
        #expect(condition())
    }
}
