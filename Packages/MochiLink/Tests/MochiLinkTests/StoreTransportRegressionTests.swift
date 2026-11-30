import Foundation
import Testing
@testable import MochiLink

@Suite(.serialized)
struct StoreTransportRegressionTests {
    @Test func receivingAFrameWaitsForAnInstalledReceiver() async throws {
        let backend = MemoryCloud()
        let reader = CloudLink(tag: "test", side: .phone, backend: backend)
        let writer = CloudLink(tag: "test", side: .mac, backend: backend)
        try await writer.send(Data("standby".utf8))
        await reader.fetch()
        #expect(backend.count == 1, "An app without its receiver yet must be able to pick the item up later.")
    }

    @Test func readSuccessDoesNotClearAWriteQuotaWarning() async throws {
        let backend = MemoryCloud()
        let link = CloudLink(tag: "test", side: .phone, backend: backend)
        let state = Problems()
        link.onProblem = { state.add($0) }
        backend.failSave = [.full]
        await #expect(throws: CloudProblem.full) { try await link.send(Data("one note".utf8)) }
        await link.fetch()
        #expect(state.all.last == .some(.full), "A successful read is possible while writes still have no room.")
    }

    @Test func secondFetchWaitsForTheReadItJoined() async throws {
        let backend = PausedReadBackend()
        let link = CloudLink(tag: "test", side: .phone, backend: backend)
        let first = Task { await link.fetch() }
        while await !backend.readStarted { await Task.yield() }
        let waitFinished = Flag()
        let second = Task { await link.fetch(); waitFinished.set() }
        try await Task.sleep(for: .milliseconds(100))
        let finishedBeforeRead = waitFinished.value
        await backend.unpause()
        await first.value
        await second.value
        #expect(!finishedBeforeRead, "A joined background-fetch caller must wait before reporting completion to iOS.")
    }

    @Test func signedOutMemoryBackendRefusesBothFreshAndPreviouslyPreparedReaders() async throws {
        let backend = MemoryCloud()
        let reader = CloudLink(tag: "test", side: .phone, backend: backend)
        let state = Problems()
        reader.onProblem = { state.add($0) }
        await reader.fetch()
        backend.account = false
        await reader.fetch()
        #expect(state.all.last == .some(.noAccount))
        let fresh = CloudLink(tag: "test", side: .phone, backend: backend)
        fresh.onProblem = { state.add($0) }
        await fresh.fetch()
        #expect(state.all.last == .some(.noAccount))
    }
}

private actor PausedReadBackend: CloudBackend {
    private(set) var readStarted = false
    private var release: CheckedContinuation<Void, Never>?

    func prepare(side: LinkSide) async throws {}
    func save(_ frame: CloudFrame) async throws {}
    func delete(_ ids: [String]) async throws {}

    func changes(since token: Data?) async throws -> CloudChanges {
        if !readStarted {
            readStarted = true
            await withCheckedContinuation { release = $0 }
        }
        return CloudChanges(frames: [], token: nil, more: false)
    }

    func unpause() {
        release?.resume()
        release = nil
    }
}
