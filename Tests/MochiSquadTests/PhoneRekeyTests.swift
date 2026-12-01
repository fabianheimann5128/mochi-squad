import Foundation
import MochiLink
import Testing
@testable import MochiSquad

/// Finding B23: the secret in the pairing code is replaced right after the first connection. Played end to end in the
/// local network: the phone that scanned the code goes on with the agreed secret, a copy of the code (a photo) reaches
/// nothing afterwards, and a restart of the Mac keeps the agreed secret.
@MainActor @Suite(.serialized) struct PhoneRekeyTests {
    final class Vault { var items = [String: String]() }

    @Test func aPhotoOfTheCodeOpensNothingOnceThePhoneHasPaired() async throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("mochi-rekey-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }
        let settings = SettingsStore(file: home.appendingPathComponent("settings.json"), system: .en)
        let vault = Vault()
        let secrets = PhoneLink.Secrets(read: { vault.items[$0] }, save: { vault.items[$1] = $0; return true }, delete: { vault.items[$0] = nil })
        let inbox = home.appendingPathComponent("phone-inbox.json")
        let mac = PhoneLink(settings: settings, secrets: secrets, useCloud: false, inbox: inbox)
        mac.history = { [] }
        var written = [String]()
        mac.onMessage = { written.append($0.text) }

        mac.beginPairing()
        guard case .waiting(let url) = mac.state else { Issue.record("no code shown"); return }
        let code = try #require(Pairing(url: url))

        // The phone scans the code and sends its half of a new secret with its hello.
        let key = Rekey.makeKey()
        let first = LinkChannel(pairing: code, side: .phone, useCloud: false)
        var frames = [LinkMessage]()
        first.onMessage = { frames.append($0.message) }
        first.start()
        defer { first.stop(); mac.stop() }
        guard try await wait(seconds: 30, "link opened", { first.linked }) else { return }
        func answer() -> RekeyAnswer? {
            for case .welcome(_, _, _, _, let rekey?) in frames.reversed() { return rekey }
            return nil
        }
        let asked = Date().addingTimeInterval(30)
        while answer() == nil, Date() < asked {
            _ = try await first.send(.hello(device: "Test iPhone", app: "1.0", key: Rekey.share(key)))
            for _ in 0..<40 where answer() == nil { try await Task.sleep(for: .milliseconds(50)) }
        }
        let rekey = try #require(answer())
        #expect(rekey.phone == Rekey.share(key))
        // Until the phone uses it, the Mac keeps the code's secret too: a lost welcome is no lost pairing.
        #expect(vault.items["phone-link-secret"] == code.secret.base64EncodedString())
        #expect(vault.items["phone-link-secret-next"] != nil)

        // The phone takes the new secret; the pairing keeps its identity (its conversation stays).
        let secret = try #require(Rekey.secret(mine: key, theirs: rekey.mac, pairing: code))
        #expect(secret != code.secret)
        let agreed = code.rekeyed(secret: secret)
        #expect(agreed.identity == code.identity && agreed.tag != code.tag && agreed.origin == code.tag)
        first.stop()
        let phone = LinkChannel(pairing: agreed, side: .phone, useCloud: false)
        phone.onMessage = { frames.append($0.message) }
        phone.start()
        defer { phone.stop() }
        guard try await wait(seconds: 30, "link on the agreed secret", { phone.linked }) else { return }
        let paired = Date().addingTimeInterval(30)
        while vault.items["phone-link-secret"] != secret.base64EncodedString(), Date() < paired {
            _ = try await phone.send(.hello(device: "Test iPhone", app: "1.0"))
            for _ in 0..<40 where vault.items["phone-link-secret"] != secret.base64EncodedString() { try await Task.sleep(for: .milliseconds(50)) }
        }
        // The Mac heard from the phone on the agreed secret: the code's secret is gone from the keychain.
        #expect(vault.items["phone-link-secret"] == secret.base64EncodedString())
        #expect(vault.items["phone-link-secret-next"] == nil)
        #expect(settings.messengers.phone?.origin == code.tag)
        try await wait { mac.state == .paired(device: "Test iPhone", direct: true) }
        // The Mac answers on the agreed secret, which proves it to the phone.
        guard try await wait(seconds: 30, "Mac proved on the agreed secret", { phone.direct }) else { return }

        // The phone's messages arrive.
        #expect(try await phone.send(.chat(ChatLine(kind: .user, from: "", text: "Mit dem neuen Schlüssel"))))
        try await wait { written == ["Mit dem neuen Schlüssel"] }

        // Someone with a photo of the code: nothing answers, nothing they send arrives.
        try await Task.sleep(for: .seconds(1))
        let photo = LinkChannel(pairing: code, side: .phone, useCloud: false)
        var heard = [LinkMessage]()
        photo.onMessage = { heard.append($0.message) }
        photo.start()
        defer { photo.stop() }
        for _ in 0..<6 {
            _ = try? await photo.send(.hello(device: "Fremdes Telefon", app: "1.0", key: Rekey.share(Rekey.makeKey())))
            _ = try? await photo.send(.chat(ChatLine(kind: .user, from: "", text: "Vom Foto des Codes")))
            try await Task.sleep(for: .milliseconds(500))
        }
        #expect(!photo.direct)
        #expect(heard.isEmpty)
        #expect(written == ["Mit dem neuen Schlüssel"])
        #expect(settings.messengers.phone?.device == "Test iPhone")
        #expect(vault.items["phone-link-secret-next"] == nil)

        // After a restart of the Mac the agreed secret is the pairing; the phone reaches it again with it.
        mac.stop()
        let again = PhoneLink(settings: settings, secrets: secrets, useCloud: false, inbox: inbox)
        again.history = { [] }
        var after = [String]()
        again.onMessage = { after.append($0.text) }
        again.start()
        defer { again.stop() }
        let back = Date().addingTimeInterval(30)
        while again.state != .paired(device: "Test iPhone", direct: true), Date() < back {
            if phone.linked { _ = try await phone.send(.hello(device: "Test iPhone", app: "1.0")) }
            try await Task.sleep(for: .milliseconds(500))
        }
        #expect(again.state == .paired(device: "Test iPhone", direct: true))
        #expect(try await phone.send(.chat(ChatLine(kind: .user, from: "", text: "Nach dem Neustart"))))
        try await wait { after == ["Nach dem Neustart"] }
    }

    /// The Mac's answer to the same phone key is the same every time (a late copy of an earlier welcome never leads
    /// the phone to another secret); a hello of the code's secret after the switch gets no new answer.
    @Test func theSameKeyGetsTheSameAnswerAndANewCodeDropsIt() throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("mochi-rekey-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }
        let settings = SettingsStore(file: home.appendingPathComponent("settings.json"), system: .en)
        let vault = Vault()
        let secrets = PhoneLink.Secrets(read: { vault.items[$0] }, save: { vault.items[$1] = $0; return true }, delete: { vault.items[$0] = nil })
        let mac = PhoneLink(settings: settings, secrets: secrets, useCloud: false, inbox: home.appendingPathComponent("phone-inbox.json"))
        defer { mac.stop() }
        var sent = [LinkMessage]()
        mac.onSend = { sent.append($0) }
        mac.beginPairing()
        let key = Rekey.share(Rekey.makeKey())
        func welcomes() -> [RekeyAnswer?] { sent.compactMap { if case .welcome(_, _, _, _, let rekey) = $0 { return .some(rekey) }; return nil } }
        mac.handle(Frame(from: .phone, message: .hello(device: "Test iPhone", app: "1.0", key: key)))
        mac.handle(Frame(from: .phone, message: .hello(device: "Test iPhone", app: "1.0", key: key)))
        #expect(welcomes().count == 2 && welcomes()[0] != nil && welcomes()[0] == welcomes()[1])
        // Another key (the phone restarted before it got an answer): a new answer replaces the old one.
        let other = Rekey.share(Rekey.makeKey())
        mac.handle(Frame(from: .phone, message: .hello(device: "Test iPhone", app: "1.0", key: other)))
        #expect(welcomes()[2]?.phone == other && welcomes()[2]?.mac != welcomes()[0]?.mac)
        // A hello without a key (older phones): no answer, the code's secret stays.
        mac.handle(Frame(from: .phone, message: .hello(device: "Test iPhone", app: "1.0")))
        #expect(welcomes()[3] == nil)
        // A new code drops the pending answer.
        #expect(vault.items["phone-link-secret-next"] != nil)
        mac.beginPairing()
        #expect(vault.items["phone-link-secret-next"] == nil)
        // The keychain refuses the new secret: no answer, nothing half done.
        let refusing = PhoneLink.Secrets(read: { vault.items[$0] }, save: { value, name in
            guard name != "phone-link-secret-next" else { return false }
            vault.items[name] = value; return true
        }, delete: { vault.items[$0] = nil })
        let strict = PhoneLink(settings: settings, secrets: refusing, useCloud: false, inbox: home.appendingPathComponent("phone-inbox-2.json"))
        defer { strict.stop() }
        var strictSent = [LinkMessage]()
        strict.onSend = { strictSent.append($0) }
        strict.beginPairing()
        strict.handle(Frame(from: .phone, message: .hello(device: "Test iPhone", app: "1.0", key: key)))
        #expect(strictSent.contains { if case .welcome(_, _, _, _, nil) = $0 { return true }; return false })
        #expect(vault.items["phone-link-secret-next"] == nil)
    }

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
