import Foundation
import MochiLink
import Testing
@testable import MochiSquad

/// The Mac side of the iPhone app, end to end in the local network: pairing by code, hello, history, chat both
/// ways, and unpairing. The phone is played by MochiLink's own phone side.
@MainActor @Suite struct PhoneLinkTests {
    @Test func phonePairsChatsAndUnpairs() async throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("mochi-phone-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }
        let settings = SettingsStore(file: home.appendingPathComponent("settings.json"))
        final class Vault { var items = [String: String]() }
        let vault = Vault()
        let secrets = PhoneLink.Secrets(read: { vault.items[$0] }, save: { vault.items[$1] = $0; return true }, delete: { vault.items[$0] = nil })
        let mac = PhoneLink(settings: settings, secrets: secrets, useCloud: false)
        mac.history = { [PhoneLine(kind: .coordinator, from: "Mochi", text: "Hallo, ich bin Mochi.")] }
        var written = [String]()
        mac.onMessage = { written.append($0) }

        mac.beginPairing()
        guard case .waiting(let url) = mac.state else { Issue.record("no code shown"); return }
        #expect(settings.messengers.phone?.device == nil && vault.items.count == 1)

        let phone = LinkChannel(pairing: try #require(Pairing(url: url)), side: .phone, useCloud: false)
        var frames = [LinkMessage]()
        phone.onMessage = { frames.append($0.message) }
        phone.start()
        defer { phone.stop(); mac.stop() }
        try await wait(seconds: 15) { phone.direct }
        #expect(try await phone.send(.hello(device: "Test iPhone", app: "1.0")))
        try await wait { mac.state == .paired(device: "Test iPhone", direct: true) }
        try await wait { frames.contains(.welcome(mac: PhoneLink.macName, owner: settings.value.owner)) }
        try await wait { frames.contains { if case .history(let lines) = $0 { return lines.first?.text == "Hallo, ich bin Mochi." }; return false } }

        // The user writes on the phone; the coordinator's answer comes back.
        #expect(try await phone.send(.chat(ChatLine(kind: .user, from: "", text: "Wie weit ist der Shop?"))))
        try await wait { written == ["Wie weit ist der Shop?"] }
        mac.send(PhoneLine(kind: .coordinator, from: "Mochi", text: "Fast fertig."))
        try await wait { frames.contains { if case .chat(let line) = $0 { return line.text == "Fast fertig." }; return false } }

        // After a restart of the app the pairing is still there.
        mac.stop()
        let again = PhoneLink(settings: settings, secrets: secrets, useCloud: false)
        again.start()
        if case .paired(let device, _) = again.state { #expect(device == "Test iPhone") } else { Issue.record("pairing lost") }
        again.stop()

        // Removing it ends it on both sides and leaves no secret behind.
        mac.start()
        // The phone reconnects by itself and says hello again, as the app does on every connection.
        let end = Date().addingTimeInterval(15)
        while mac.state != .paired(device: "Test iPhone", direct: true), Date() < end {
            if phone.direct { _ = try await phone.send(.hello(device: "Test iPhone", app: "1.0")) }
            try await Task.sleep(for: .milliseconds(500))
        }
        #expect(mac.state == .paired(device: "Test iPhone", direct: true))
        mac.forget()
        try await wait { frames.contains(.unpair) }
        #expect(mac.state == .off && settings.messengers.phone == nil && vault.items.isEmpty)
    }

    private func wait(seconds: Double = 5, sourceLocation: SourceLocation = #_sourceLocation, _ condition: () -> Bool) async throws {
        let end = Date().addingTimeInterval(seconds)
        while !condition(), Date() < end { try await Task.sleep(for: .milliseconds(50)) }
        #expect(condition(), sourceLocation: sourceLocation)
    }
}
