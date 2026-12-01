import CryptoKit
import Foundation

/// What the iPhone learns from the QR code on the Mac: which Mac it is, its name, and the secret both share from
/// then on. Nothing else is needed to connect: no account, no server.
public struct Pairing: Codable, Equatable, Sendable {
    public static let scheme = "mochisquad"
    public static let version = 1

    /// The Mac's link id; also the name its local service is announced under.
    public let mac: UUID
    /// What the user calls the Mac, shown on the phone.
    public let name: String
    /// 32 random bytes. Whoever has them can talk to this Mac's coordinator, so they only ever travel in the QR code.
    public let secret: Data
    /// The tag of the code this pairing began with, once its secret has been replaced (finding B23): the phone and the
    /// Mac agree on a new secret right after the first connection, so a photo of the code no longer opens anything.
    /// Nil while the pairing still uses the secret from the code (and in pairings saved before this existed).
    public let origin: String?

    public init(mac: UUID = UUID(), name: String, secret: Data? = nil, origin: String? = nil) {
        self.mac = mac
        self.name = String(name.prefix(60))
        self.secret = secret ?? Self.randomSecret()
        self.origin = origin
    }

    /// The same pairing with the secret both sides agreed on; it keeps naming the code it began with.
    public func rekeyed(secret: Data) -> Pairing {
        Pairing(mac: mac, name: name, secret: secret, origin: origin ?? tag)
    }

    public static func randomSecret() -> Data {
        SymmetricKey(size: .bits256).withUnsafeBytes { Data($0) }
    }

    /// mochisquad://pair?v=1&mac=<uuid>&k=<secret, base64url>&n=<name>
    public var url: URL {
        var parts = URLComponents()
        parts.scheme = Self.scheme
        parts.host = "pair"
        parts.queryItems = [URLQueryItem(name: "v", value: String(Self.version)),
                            URLQueryItem(name: "mac", value: mac.uuidString),
                            URLQueryItem(name: "k", value: Self.base64url(secret)),
                            URLQueryItem(name: "n", value: name)]
        return parts.url!
    }

    /// The pairing a scanned code holds, or nil for anything else (another app's code, a damaged or old one).
    public init?(url: URL) {
        guard url.scheme == Self.scheme, url.host == "pair",
              let parts = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        let value = { (key: String) in parts.queryItems?.first { $0.name == key }?.value }
        guard value("v") == String(Self.version), let mac = value("mac").flatMap(UUID.init(uuidString:)),
              let secret = value("k").flatMap(Self.data(base64url:)), secret.count == 32 else { return nil }
        self.init(mac: mac, name: value("n") ?? "Mac", secret: secret)
    }

    public init?(text: String) {
        guard let url = URL(string: text.trimmingCharacters(in: .whitespacesAndNewlines)) else { return nil }
        self.init(url: url)
    }

    static func base64url(_ data: Data) -> String {
        data.base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    static func data(base64url text: String) -> Data? {
        var base = text.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        while base.count % 4 != 0 { base += "=" }
        return Data(base64Encoded: base)
    }

    /// A short, stable id of this pairing that reveals nothing about the secret: used to find each other's
    /// messages in iCloud and the Mac's service in the local network.
    public var tag: String {
        let digest = HMAC<SHA256>.authenticationCode(for: Data("mochi-link-tag".utf8), using: SymmetricKey(data: secret))
        return Data(digest).prefix(8).map { String(format: "%02x", $0) }.joined()
    }
}
