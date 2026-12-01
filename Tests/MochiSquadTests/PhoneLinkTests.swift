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
        var frames = [LinkMessage]()
        phone.onMessage = { frames.append($0.message) }
        phone.start()
        defer { phone.stop(); mac.stop() }
        // Open, but not "connected" before the Mac has proved the pairing with its first frame.
        // Each stage is observed on its own and a failed handshake ends the test with its state, instead of
        // leaving a row of follow-up failures that say nothing about the cause.
        guard try await wait(seconds: 30, "link opened", { phone.linked }) else { return }
        #expect(!phone.direct)
        // Like the app, the phone says hello again until the Mac answers (a hello sent while the link is still
        // settling under load may not arrive).
        let paired = Date().addingTimeInterval(30)
        while mac.state != .paired(device: "Test iPhone", direct: true), Date() < paired {
            _ = try await phone.send(.hello(device: "Test iPhone", app: "1.0"))
            for _ in 0..<40 where mac.state != .paired(device: "Test iPhone", direct: true) { try await Task.sleep(for: .milliseconds(50)) }
        }
        guard try await wait(seconds: 1, "pairing confirmed, Mac state \(mac.state)", {
            mac.state == .paired(device: "Test iPhone", direct: true) }) else { return }
        // The welcome says whether this Mac reads iCloud: a phone away from home learns it cannot be reached there.
        try await wait { frames.contains(.welcome(mac: PhoneLink.macName, owner: settings.value.owner, inbox: true, cloud: false)) }
        try await wait { phone.direct }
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
    private func wait(seconds: Double = 20, _ what: @autoclosure () -> String = "", sourceLocation: SourceLocation = #_sourceLocation,
                      _ condition: () -> Bool) async throws -> Bool {
        let end = Date().addingTimeInterval(seconds)
        while !condition(), Date() < end { try await Task.sleep(for: .milliseconds(50)) }
        let met = condition()
        #expect(met, "\(what())", sourceLocation: sourceLocation)
        return met
    }
}
