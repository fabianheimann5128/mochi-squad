import Combine
import Foundation
import MochiLink
import Testing
@testable import MochiSquad

/// The Mac side of the iPhone app, end to end in the local network: pairing by code, hello, history, chat both
/// ways, and unpairing. The phone is played by MochiLink's own phone side.
@MainActor @Suite struct PhoneLinkTests {
    @Test func fileStoreRequiresTestBundleAndPrivateDirectory() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        #expect(PhoneLink.Secrets.testStore(bundleID: "dev.mochisquad.app", directory: directory.path) == nil)
        #expect(PhoneLink.Secrets.testStore(bundleID: "dev.mochisquad.test", directory: nil) == nil)
        let store = try #require(PhoneLink.Secrets.testStore(bundleID: "dev.mochisquad.test", directory: directory.path))
        #expect(store.save("fixture", "sample"))
        #expect(store.read("sample") == "fixture")
        let attributes = try FileManager.default.attributesOfItem(atPath: directory.appendingPathComponent("sample").path)
        #expect(attributes[.posixPermissions] as? Int == 0o600)
        store.delete("sample")
        #expect(store.read("sample") == nil)
    }

    @Test func phonePairsChatsAndUnpairs() async throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("mochi-phone-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }
        let settings = SettingsStore(file: home.appendingPathComponent("settings.json"), system: .en)
        final class Vault { var items = [String: String]() }
        let vault = Vault()
        let secrets = PhoneLink.Secrets(read: { vault.items[$0] }, save: { vault.items[$1] = $0; return true }, delete: { vault.items[$0] = nil })
        let mac = PhoneLink(settings: settings, secrets: secrets, useCloud: false, inbox: home.appendingPathComponent("phone-inbox.json"))
        let initial = PhoneLine(kind: .coordinator, from: "Mochi", text: "Hallo, ich bin Mochi.")
        mac.history = { [initial] }
        let routine = TeamSnapshot.Routine(id: "sample", agent: "Mira", summary: "daily", task: "Check", running: false)
        mac.snapshot = { TeamSnapshot(project: "Shop", coordinator: "Mochi", members: [], routines: [routine]) }
        var started: String?
        mac.onStartRoutine = { id, _ in started = id }
        var written = [String]()
        mac.onMessage = { written.append($0.text) }

        mac.beginPairing()
        guard case .waiting(let url) = mac.state else { Issue.record("no code shown"); return }
        #expect(settings.messengers.phone?.device == nil && vault.items.count == 1)

        let phone = LinkChannel(pairing: try #require(Pairing(url: url)), side: .phone, useCloud: false)
        // Every step of the handshake with its time, so a failure names the first transition that did not happen.
        let timeline = Timeline()
        var frames = [LinkMessage]()
        phone.onMessage = { frames.append($0.message); timeline.note("phone got \(Self.name(of: $0.message))") }
        phone.onDirect = { timeline.note("phone direct \($0)") }
        let watch = mac.$state.sink { timeline.note("mac state \($0)") }
        defer { watch.cancel() }
        // Like the app, the phone says hello on every connection it opens (C07). The phone gives up on a connection
        // the Mac has not answered within 8 s and opens a new one; under the load of the full run the Mac's answer
        // to a hello can come later than that (its main actor is busy), and the new connection then waited for a
        // hello that only the app, not this test, used to send: the Mac never trusted it, and nothing went through.
        phone.onOpen = { [weak phone] in
            timeline.note("phone open, says hello")
            Task { _ = try? await phone?.send(.hello(device: "Test iPhone", app: "1.0")) }
        }
        phone.start()
        defer { phone.stop(); mac.stop() }
        // Open, but not "connected" before the Mac has proved the pairing with its first frame.
        // Each stage is observed on its own and a failed handshake ends the test with its timeline, instead of
        // leaving a row of follow-up failures that say nothing about the cause.
        guard try await wait(seconds: 30, "link opened", timeline, { phone.linked }) else { return }
        guard try await wait(seconds: 60, "pairing confirmed, Mac state \(mac.state)", timeline, {
            mac.state == .paired(device: "Test iPhone", direct: true) }) else { return }
        // The welcome says whether this Mac reads iCloud: a phone away from home learns it cannot be reached there.
        guard try await wait(seconds: 60, "welcome on the phone", timeline, {
            frames.contains(.welcome(mac: PhoneLink.macName, owner: settings.value.owner, inbox: true, cloud: false)) }) else { return }
        guard try await wait(seconds: 30, "phone direct", timeline, { phone.direct }) else { return }
        try await wait { frames.contains { if case .history(let lines) = $0 { return lines.first?.text == "Hallo, ich bin Mochi." }; return false } }

        try await wait { frames.contains { if case .snapshot(let team) = $0 { return team.routines == [routine] }; return false } }
        #expect(try await phone.send(.startRoutine(routine.id)))
        try await wait { started == routine.id }
        let histories = frames.filter { $0 == .history([initial]) }.count
        #expect(try await phone.send(.hello(device: "Test iPhone", app: "1.0")))
        try await wait { frames.filter { $0 == .history([initial]) }.count == histories + 1 }

        // The user writes on the phone; the coordinator's answer comes back.
        #expect(try await phone.send(.chat(ChatLine(kind: .user, from: "", text: "Wie weit ist der Shop?"))))
        try await wait { written == ["Wie weit ist der Shop?"] }
        mac.send(PhoneLine(kind: .coordinator, from: "Mochi", text: "Fast fertig."))
        try await wait { frames.contains { if case .chat(let line) = $0 { return line.text == "Fast fertig." }; return false } }

        // After a restart of the app the pairing is still there.
        mac.stop()
        let again = PhoneLink(settings: settings, secrets: secrets, useCloud: false, inbox: home.appendingPathComponent("phone-inbox.json"))
        again.start()
        if case .paired(let device, _) = again.state { #expect(device == "Test iPhone") } else { Issue.record("pairing lost") }
        again.stop()

        // Removing it ends it on both sides and leaves no secret behind.
        mac.start()
        // The phone reconnects by itself and says hello again, as the app does on every connection.
        let end = Date().addingTimeInterval(30)
        while mac.state != .paired(device: "Test iPhone", direct: true), Date() < end {
            if phone.linked { _ = try await phone.send(.hello(device: "Test iPhone", app: "1.0")) }
            try await Task.sleep(for: .milliseconds(500))
        }
        #expect(mac.state == .paired(device: "Test iPhone", direct: true))
        mac.forget()
        try await wait { frames.contains(.unpair) }
        #expect(mac.state == .off && settings.messengers.phone == nil && vault.items.isEmpty)
    }

    /// Waits for `condition`; the default bound is generous because the full run shares the main actor with other
    /// suites (the condition is checked every 50 ms, so a passing run is not slower).
    @discardableResult
    private func wait(seconds: Double = 20, _ what: @autoclosure () -> String = "", _ timeline: Timeline? = nil,
                      sourceLocation: SourceLocation = #_sourceLocation, _ condition: () -> Bool) async throws -> Bool {
        let end = Date().addingTimeInterval(seconds)
        while !condition(), Date() < end { try await Task.sleep(for: .milliseconds(50)) }
        let met = condition()
        if let timeline, !met {
            timeline.note("MISSING: \(what())")
            #expect(met, "first missing step: \(what())\n\(timeline.text)", sourceLocation: sourceLocation)
        } else {
            #expect(met, "\(what())", sourceLocation: sourceLocation)
        }
        return met
    }

    /// The handshake's events, each with the seconds since the test began.
    final class Timeline: @unchecked Sendable {
        private let start = Date()
        private let lock = NSLock()
        private var lines = [String]()
        func note(_ event: String) {
            let line = String(format: "%7.3f s  ", Date().timeIntervalSince(start)) + event
            lock.withLock { lines.append(line) }
        }
        var text: String { lock.withLock { lines.joined(separator: "\n") } }
    }

    private static func name(of message: LinkMessage) -> String {
        String(describing: message).prefix(while: { $0 != "(" }).description
    }
}
