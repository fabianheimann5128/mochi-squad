import Foundation
import Testing
@testable import MochiLink

@Suite(.serialized)
struct TransportClockAudit {
    @Test func hundredOrdinaryMessages() async throws {
        let cloud = MemoryCloud()
        let pairing = Pairing(name: "Test-Mac")
        let mac = LinkChannel(pairing: pairing, side: .mac, useCloud: true, cloudBackend: cloud)
        let phone = LinkChannel(pairing: pairing, side: .phone, useCloud: true, cloudBackend: cloud)
        let (stream, done) = AsyncStream<Frame>.makeStream()
        let timeout = Task {
            do { try await Task.sleep(for: .seconds(15)) } catch { return }
            done.finish()
        }
        defer { timeout.cancel(); done.finish() }
        mac.onMessage = { done.yield($0) }
        var reader = stream.makeAsyncIterator()
        var samples: [Double] = []
        for index in 0..<100 {
            let id = UUID()
            let line = ChatLine(id: id, kind: .user, from: "Test", text: "Kurze Rückfrage \(index)")
            let start = DispatchTime.now().uptimeNanoseconds
            #expect(try await phone.send(.chat(line)))
            await mac.fetch()
            let got = try #require(await reader.next())
            #expect(got.message == .chat(line))
            samples.append(Double(DispatchTime.now().uptimeNanoseconds - start) / 1_000_000)
        }
        #expect(cloud.count == 0)
        done.finish()
        let sorted = samples.sorted()
        print("AUDIT 100 chat frames ms p50", sorted[49], "p95", sorted[94], "max", sorted[99])
    }
}

extension TransportClockAudit {
    /// A clocked model of the Mac's four-second poll. It uses the actual encrypted message channel and memory backend.
    @Test func oneForegroundPollingPeriod() async throws {
        let cloud = MemoryCloud()
        let pairing = Pairing(name: "Test-Mac")
        let mac = LinkChannel(pairing: pairing, side: .mac, useCloud: true, cloudBackend: cloud)
        let phone = LinkChannel(pairing: pairing, side: .phone, useCloud: true, cloudBackend: cloud)
        let (stream, done) = AsyncStream<Frame>.makeStream()
        let timeout = Task {
            do { try await Task.sleep(for: .seconds(15)) } catch { return }
            done.finish()
        }
        defer { timeout.cancel(); done.finish() }
        mac.onMessage = { done.yield($0) }
        var reader = stream.makeAsyncIterator()
        var times: [UInt64] = []
        let start = ContinuousClock.now
        for offsetMS in [100, 2050, 3850] {
            try await Task.sleep(until: start.advanced(by: .milliseconds(offsetMS)), clock: .continuous)
            times.append(DispatchTime.now().uptimeNanoseconds)
            #expect(try await phone.send(.chat(ChatLine(kind: .user, from: "Test", text: "Notiz \(offsetMS)"))))
        }
        try await Task.sleep(until: start.advanced(by: .seconds(4)), clock: .continuous)
        await mac.fetch()
        for (i, phase) in [100, 2050, 3850].enumerated() {
            let frame = try #require(await reader.next())
            if case .chat(let line) = frame.message { #expect(line.text == "Notiz \(phase)") }
            else { Issue.record("Ordinary chat line missing") }
            print("AUDIT poll offset",phase,"ms latency",Double(DispatchTime.now().uptimeNanoseconds-times[i])/1_000_000)
        }
        done.finish()
    }
}
