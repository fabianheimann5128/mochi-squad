import CryptoKit
import Foundation

/// Finding B23: the secret in the pairing code is only for the first connection. Right after it, the phone and the
/// Mac each make a fresh key pair, exchange the public halves inside the sealed link and derive a new secret from
/// both, salted with the code's secret. Someone with a photo of the code can read neither half's private part, so
/// the new secret stays unknown to them; once the Mac has heard from the phone with it, the code opens nothing more.
public enum Rekey {
    public typealias Key = Curve25519.KeyAgreement.PrivateKey
    static let info = Data("mochi-link-rekey-v1".utf8)

    public static func makeKey() -> Key { Key() }

    /// The public half that travels (32 bytes).
    public static func share(_ key: Key) -> Data { key.publicKey.rawRepresentation }

    /// The new secret, the same on both sides: their key, our key, salted with the pairing's current secret. Nil for a
    /// damaged public key.
    public static func secret(mine: Key, theirs: Data, pairing: Pairing) -> Data? {
        guard theirs.count == 32, let other = try? Curve25519.KeyAgreement.PublicKey(rawRepresentation: theirs),
              let shared = try? mine.sharedSecretFromKeyAgreement(with: other) else { return nil }
        let key = shared.hkdfDerivedSymmetricKey(using: SHA256.self, salt: pairing.secret, sharedInfo: info, outputByteCount: 32)
        return key.withUnsafeBytes { Data($0) }
    }

    /// The Mac's pending replacement while the phone has not used it yet: kept across a restart of the Mac, so every
    /// welcome for the same phone key carries the same answer (a late copy then never leads the phone astray).
    public struct Pending: Codable, Equatable, Sendable {
        public let phone: Data
        public let mac: Data
        public let secret: Data
        public init(phone: Data, mac: Data, secret: Data) { self.phone = phone; self.mac = mac; self.secret = secret }

        /// The answer for a phone key: the same as before for the same key, a new one for another.
        public static func answer(for phone: Data, pairing: Pairing, keeping previous: Pending?) -> Pending? {
            if let previous, previous.phone == phone { return previous }
            let mine = makeKey()
            guard let secret = Rekey.secret(mine: mine, theirs: phone, pairing: pairing) else { return nil }
            return Pending(phone: phone, mac: share(mine), secret: secret)
        }
    }
}

/// The Mac's half of the new secret in its welcome, and which phone key it answers (an answer to an earlier key of
/// the phone, after the phone restarted, is ignored there).
public struct RekeyAnswer: Codable, Equatable, Sendable {
    public let phone: Data
    public let mac: Data
    public init(phone: Data, mac: Data) { self.phone = phone; self.mac = mac }
}
