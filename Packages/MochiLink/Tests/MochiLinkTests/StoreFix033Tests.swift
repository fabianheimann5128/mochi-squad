import Foundation
import Testing
@testable import MochiLink

/// The review of 30 November (iPhone 0.3.3 build 5), transport side: a frame leaves iCloud only once the app kept it,
/// nothing goes into iCloud for a Mac that does not read it, requests carry their own id, a pairing is its key, and
/// a failed write of the conversation is not lost. Memory stand-ins only, no network, no account.
@Suite(.serialized) struct StoreFix033Tests {
    final class Box<T>: @unchecked Sendable {
        private let lock = NSLock()
        private var value: T
        init(_ value: T) { self.value = value }
        var get: T { lock.withLock { value } }
        func set(_ new: T) { lock.withLock { value = new } }
        func update(_ change: (inout T) -> Void) { lock.withLock { change(&value) } }
    }

    // MARK: Kept before deleted

    @Test func aFrameTheAppCouldNotKeepStaysInICloudAndComesAgain() async throws {
        let cloud = MemoryCloud()
        let pairing = Pairing(name: "Test-Mac")
        let mac = LinkChannel(pairing: pairing, side: .mac, useCloud: true, cloudBackend: cloud)
        let phone = LinkChannel(pairing: pairing, side: .phone, useCloud: true, cloudBackend: cloud)
        let keeps = Box(false)
        let seen = Box([String]())
        phone.accept = { frame in
            if case .chat(let line) = frame.message { seen.update { $0.append(line.text) } }
            return keeps.get
        }
        #expect(try await mac.send(.chat(ChatLine(kind: .coordinator, from: "Mochi", text: "first"))))
        #expect(try await mac.send(.chat(ChatLine(kind: .coordinator, from: "Mochi", text: "second"))))
        // The app is ending (or its disk is full): nothing is deleted, and nothing after the first frame is handed on.
        #expect(await phone.fetch() == .failed)
        #expect(cloud.count == 2 && seen.get == ["first"])
        // Next time it can keep them: the same frames come again, in order, and only now leave iCloud.
        keeps.set(true)
        #expect(await phone.fetch() == .newData)
        #expect(seen.get == ["first", "first", "second"] && cloud.count == 0)
        #expect(await phone.fetch() == .noData)
    }

    @Test func aPageWithARecordThatCouldNotBeReadIsReadAgain() async throws {
        let backend = FlakyPage()
        let link = CloudLink(tag: "t", side: .phone, backend: backend)
        let got = Box([Data]())
        link.receive = { data in got.update { $0.append(data) }; return true }
        await link.fetch()
        // The readable frame is taken, but the place where reading left off does not move past the page.
        #expect(got.get == [Data("a".utf8)] && link.changeToken == nil)
        await link.fetch()
        #expect(got.get == [Data("a".utf8), Data("b".utf8)] && link.changeToken == Data("2".utf8))
    }

    // MARK: Only the direct way for a Mac without iCloud

    @Test func nothingIsStoredInICloudForAMacThatDoesNotReadIt() async throws {
        let cloud = MemoryCloud()
        let phone = LinkChannel(pairing: Pairing(name: "Test-Mac"), side: .phone, useCloud: true, cloudBackend: cloud)
        let sent = try await phone.send(.chat(ChatLine(kind: .user, from: "", text: "Order", squad: "s")), viaCloud: false)
        #expect(!sent && cloud.saves == 0 && cloud.count == 0)
        // With iCloud allowed the same message goes there.
        #expect(try await phone.send(.chat(ChatLine(kind: .user, from: "", text: "Order", squad: "s"))))
        #expect(cloud.saves == 1)
    }

    // MARK: Request ids

    @Test func requestIdsTravelAndOlderFramesStillRead() throws {
        let op = UUID()
        for message: LinkMessage in [.startRoutine("r1", op: op),
                                     .saveRoutine(task: "Report", hour: 8, minute: 0, days: [1], squad: "Shop", squadID: "x", op: op)] {
            let data = try JSONEncoder().encode(message)
            let back = try JSONDecoder().decode(LinkMessage.self, from: data)
            #expect(back == message && back.operation == op)
        }
        // A frame of an older phone (no id) reads as before; an older Mac ignores the new field.
        let old = try JSONDecoder().decode(LinkMessage.self, from: Data(#"{"startRoutine":{"_0":"r1"}}"#.utf8))
        #expect(old == .startRoutine("r1") && old.operation == nil)
    }

    // MARK: The pairing is its key

    @Test func aNewKeyForTheSameMacIsAnotherPairing() {
        let mac = UUID()
        let first = Pairing(mac: mac, name: "Mac")
        let second = Pairing(mac: mac, name: "Mac")
        #expect(first.identity != second.identity)
        let again = Pairing(mac: mac, name: "Renamed", secret: first.secret)
        #expect(first.identity == again.identity)
    }

    // MARK: Sealer upkeep

    @Test func aBusyPairingDoesNotFilterAllItsFramesOnEveryNewOne() throws {
        let pairing = Pairing(name: "Mac")
        let mac = Sealer(pairing: pairing, side: .mac)
        let phone = Sealer(pairing: pairing, side: .phone)
        for index in 0..<5_100 { _ = try phone.open(try mac.seal(.chat(ChatLine(kind: .notice, from: "", text: "\(index)")))) }
        // All young: one clear-out freed nothing, so the next one waits for another thousand frames.
        #expect(phone.pruneThreshold > 5_000)
        // A frame forgotten (its receiver could not keep it) is let through again.
        let data = try mac.seal(.refresh)
        let frame = try phone.open(data)
        #expect(throws: Sealer.Failure.duplicate) { try phone.open(data) }
        phone.forget(frame.id)
        #expect(try phone.open(data).id == frame.id)
    }

    // MARK: Routine words

    @Test func aRoutineScheduleReadsLikeOnTheMac() {
        func en(_ a: String, _ b: String) -> String { a }
        func de(_ a: String, _ b: String) -> String { b }
        #expect(RoutineWording.summary(hour: 8, minute: 0, days: [], en) == "daily at 08:00")
        #expect(RoutineWording.summary(hour: 8, minute: 0, days: Array(1...7), de) == "täglich um 08:00")
        #expect(RoutineWording.summary(hour: 7, minute: 30, days: [1, 2, 3, 4, 5], en) == "Mon–Fri at 07:30")
        #expect(RoutineWording.summary(hour: 8, minute: 0, days: [2, 3, 4, 5, 6, 7], de) == "Di, Mi, Do, Fr, Sa, So um 08:00")
        #expect(RoutineWording.dayName(1, de) == "Montag" && RoutineWording.dayName(7, en) == "Sunday")
    }

    // MARK: The conversation on disk

    @Test func aFailedWriteKeepsTheLatestStateAndWritesItLater() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("writer-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("conversation.json")
        let writer = LatestWriter(label: "test.writer")
        writer.retryAfter = 60
        let failing = Box(false)
        writer.writeBytes = { data, url, options in
            if failing.get { throw CocoaError(.fileWriteOutOfSpace) }
            try data.write(to: url, options: options)
        }
        writer.write(["A"], to: file)
        #expect(writer.flush())
        failing.set(true)
        writer.write(["A", "B"], to: file)
        #expect(!writer.flush() && writer.failing)
        #expect(try JSONDecoder().decode([String].self, from: Data(contentsOf: file)) == ["A"])
        // The storage is back: the state that failed is written, not lost.
        failing.set(false)
        #expect(writer.flush() && !writer.failing)
        #expect(try JSONDecoder().decode([String].self, from: Data(contentsOf: file)) == ["A", "B"])
    }

    // MARK: Background fetch outcome

    @Test func aFetchSaysWhatItBrought() async throws {
        let cloud = MemoryCloud()
        let pairing = Pairing(name: "Test-Mac")
        let mac = LinkChannel(pairing: pairing, side: .mac, useCloud: true, cloudBackend: cloud)
        let phone = LinkChannel(pairing: pairing, side: .phone, useCloud: true, cloudBackend: cloud)
        phone.accept = { _ in true }
        #expect(await phone.fetch() == .noData)
        #expect(try await mac.send(.refresh))
        #expect(await phone.fetch() == .newData)
        cloud.account = false
        #expect(await phone.fetch() == .failed)
    }
}

/// A zone whose first read has a record that cannot be read for now (CloudKit: a passing error for one record).
private final class FlakyPage: CloudBackend, @unchecked Sendable {
    private let lock = NSLock()
    private var reads = 0
    func prepare(side: LinkSide) async throws {}
    func save(_ frame: CloudFrame) async throws {}
    func delete(_ ids: [String]) async throws {}
    func changes(since token: Data?) async throws -> CloudChanges {
        let read = lock.withLock { reads += 1; return reads }
        let a = CloudFrame(id: "a", tag: "t", to: "phone", payload: Data("a".utf8), created: Date(timeIntervalSince1970: 1))
        let b = CloudFrame(id: "b", tag: "t", to: "phone", payload: Data("b".utf8), created: Date(timeIntervalSince1970: 2))
        if read == 1 { return CloudChanges(frames: [a], token: Data("2".utf8), more: false, incomplete: true) }
        // `a` was deleted after the first read, so the page now brings `b` only.
        return CloudChanges(frames: [b], token: Data("2".utf8), more: false)
    }
}
