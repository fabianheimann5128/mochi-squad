import CryptoKit
import Foundation
import Testing
@testable import MochiLink

/// Finding B23: the new secret after the code, and what it keeps of the pairing.
@Suite struct RekeyTests {
    @Test func bothSidesAgreeAndOnlyTheyCan() throws {
        let code = Pairing(name: "Mac")
        let phone = Rekey.makeKey(), mac = Rekey.makeKey()
        let onPhone = try #require(Rekey.secret(mine: phone, theirs: Rekey.share(mac), pairing: code))
        let onMac = try #require(Rekey.secret(mine: mac, theirs: Rekey.share(phone), pairing: code))
        #expect(onPhone == onMac && onPhone.count == 32 && onPhone != code.secret)
        // Someone with the code and both public halves (all that ever travels) but neither private part: another secret.
        let guess = try #require(Rekey.secret(mine: Rekey.makeKey(), theirs: Rekey.share(mac), pairing: code))
        #expect(guess != onPhone)
        // Salted with the code: the same halves with another code give another secret.
        let otherCode = Pairing(mac: code.mac, name: "Mac")
        #expect(Rekey.secret(mine: phone, theirs: Rekey.share(mac), pairing: otherCode) != onPhone)
        #expect(Rekey.secret(mine: phone, theirs: Data(repeating: 1, count: 5), pairing: code) == nil)
    }

    @Test func theAgreedPairingKeepsItsIdentityAndSealsApart() throws {
        let code = Pairing(name: "Mac")
        let next = code.rekeyed(secret: Pairing.randomSecret())
        #expect(next.mac == code.mac && next.name == code.name && next.origin == code.tag && next.identity == code.identity)
        #expect(next.tag != code.tag)
        // Once more: still named after the first code.
        #expect(next.rekeyed(secret: Pairing.randomSecret()).origin == code.tag)
        // A frame sealed with the code's secret does not open with the agreed one.
        let sealed = try Sealer(pairing: code, side: .phone).seal(.refresh)
        #expect(throws: Sealer.Failure.damaged) { try Sealer(pairing: next, side: .mac).open(sealed) }
        // Saved and read back, with the origin; a pairing saved before (no origin) still reads.
        let data = try JSONEncoder().encode(next)
        #expect(try JSONDecoder().decode(Pairing.self, from: data) == next)
        var old = try JSONSerialization.jsonObject(with: JSONEncoder().encode(code)) as! [String: Any]
        old["origin"] = nil
        let restored = try JSONDecoder().decode(Pairing.self, from: JSONSerialization.data(withJSONObject: old))
        #expect(restored == code && restored.origin == nil)
    }

    @Test func helloAndWelcomeStillReadWithoutTheNewFields() throws {
        let decoder = JSONDecoder()
        let hello = try decoder.decode(LinkMessage.self, from: Data(#"{"hello":{"device":"iPhone","app":"1.0","binds":true}}"#.utf8))
        #expect(hello == .hello(device: "iPhone", app: "1.0", binds: true))
        let welcome = try decoder.decode(LinkMessage.self, from: Data(#"{"welcome":{"mac":"Mac","owner":"Alex","inbox":true}}"#.utf8))
        #expect(welcome == .welcome(mac: "Mac", owner: "Alex", inbox: true))
        // The new fields travel and come back.
        let answer = RekeyAnswer(phone: Data(repeating: 2, count: 32), mac: Data(repeating: 3, count: 32))
        let message = LinkMessage.welcome(mac: "Mac", owner: "Alex", inbox: true, cloud: true, rekey: answer)
        #expect(try decoder.decode(LinkMessage.self, from: JSONEncoder().encode(message)) == message)
    }

    @Test func aPendingAnswerIsKeptForTheSameKey() throws {
        let code = Pairing(name: "Mac")
        let phone = Rekey.share(Rekey.makeKey())
        let first = try #require(Rekey.Pending.answer(for: phone, pairing: code, keeping: nil))
        #expect(Rekey.Pending.answer(for: phone, pairing: code, keeping: first) == first)
        let other = try #require(Rekey.Pending.answer(for: Rekey.share(Rekey.makeKey()), pairing: code, keeping: first))
        #expect(other.secret != first.secret)
    }
}
