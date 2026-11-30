import CryptoKit
import Foundation

/// End-to-end encryption between one Mac and one phone. Each direction has its own key, derived from the shared
/// secret; every frame is sealed with ChaChaPoly, so whatever carries it (the network, iCloud) can neither read nor
/// change it. Frames are accepted once and only while fresh.
public final class Sealer: @unchecked Sendable {
    public enum Failure: Error, Equatable { case damaged, wrongSender, stale, duplicate, tooLarge }

    public static let maxFrame = 1 << 20
    /// Older frames are refused: a recorded frame cannot be played back later.
    public static let maxAge: TimeInterval = 7 * 86_400

    public let side: LinkSide
    private let sending: SymmetricKey
    private let receiving: SymmetricKey
    private let lock = NSLock()
    private var seen = [UUID: Date]()
    /// Above this many remembered frames the expired ones are cleared out. Raised after a clear-out that freed too
    /// little (every frame still young), so a busy pairing does not filter the whole list again on every frame.
    private var pruneAbove = Sealer.rememberedFrames
    static let rememberedFrames = 5000
    /// Counts the frames sealed here, so the other side can order two of the same millisecond (Frame.seq).
    private var sealed = 0

    public init(pairing: Pairing, side: LinkSide) {
        self.side = side
        let master = SymmetricKey(data: pairing.secret)
        func key(_ direction: String) -> SymmetricKey {
            HKDF<SHA256>.deriveKey(inputKeyMaterial: master, salt: Data("mochi-link-v1".utf8), info: Data(direction.utf8), outputByteCount: 32)
        }
        sending = key(side.rawValue + "->" + side.other.rawValue)
        receiving = key(side.other.rawValue + "->" + side.rawValue)
    }

    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .millisecondsSince1970
        return encoder
    }()
    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .millisecondsSince1970
        return decoder
    }()

    /// A message from this side, sealed.
    public func seal(_ message: LinkMessage) throws -> Data {
        lock.lock()
        sealed += 1
        let seq = sealed
        lock.unlock()
        return try seal(Frame(from: side, message: message, seq: seq))
    }

    public func seal(_ frame: Frame) throws -> Data {
        let plain = try Self.encoder.encode(frame)
        let box = try ChaChaPoly.seal(plain, using: sending)
        let data = Data([1]) + box.combined
        guard data.count <= Self.maxFrame else { throw Failure.tooLarge }
        return data
    }

    /// The frame inside `data`, if it was sealed by the other side with this pairing, is fresh and was not seen yet.
    public func open(_ data: Data, now: Date = Date()) throws -> Frame {
        guard data.count > 1, data.count <= Self.maxFrame, data.first == 1,
              let box = try? ChaChaPoly.SealedBox(combined: data.dropFirst()),
              let plain = try? ChaChaPoly.open(box, using: receiving),
              let frame = try? Self.decoder.decode(Frame.self, from: plain) else { throw Failure.damaged }
        guard frame.from == side.other else { throw Failure.wrongSender }
        guard abs(now.timeIntervalSince(frame.sent)) < Self.maxAge else { throw Failure.stale }
        lock.lock(); defer { lock.unlock() }
        if seen[frame.id] != nil { throw Failure.duplicate }
        seen[frame.id] = frame.sent
        if seen.count > pruneAbove {
            let cutoff = now.addingTimeInterval(-Self.maxAge)
            seen = seen.filter { $0.value > cutoff }
            // Everything still young: the next clear-out waits for another thousand frames (the age limit itself
            // keeps holding, a frame older than a week is refused above whether it is remembered or not).
            pruneAbove = max(Self.rememberedFrames, seen.count + 1000)
        }
        return frame
    }

    /// Forgets that a frame was opened: its receiver could not keep it (the app could not save it), so the same
    /// frame read again later is handed on once more instead of being taken for a copy.
    public func forget(_ id: UUID) {
        lock.lock(); defer { lock.unlock() }
        seen[id] = nil
    }

    /// How many full clear-outs of the remembered frames would run (for the tests).
    var pruneThreshold: Int { lock.lock(); defer { lock.unlock() }; return pruneAbove }
}
