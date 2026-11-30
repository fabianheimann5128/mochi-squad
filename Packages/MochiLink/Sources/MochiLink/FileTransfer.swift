import CryptoKit
import Foundation

/// One piece of a file on its way between phone and Mac. A file travels as several pieces, each small enough for one
/// sealed frame (1 MiB) and one iCloud record (900 KB), and is put together again on the other side. The whole file's
/// SHA-256 is checked before it is used; a file that does not add up is dropped.
public struct FilePart: Codable, Equatable, Sendable {
    public enum Kind: String, Codable, Sendable {
        /// A photo from the phone's camera or library.
        case photo
        /// A document the phone scanned (PDF).
        case scan
        /// Any other file the user picked on the phone.
        case document
        /// A file the Mac sends back: one an answer named.
        case result
    }

    public let transfer: UUID
    /// The file's name only, never a path.
    public let name: String
    public let kind: Kind
    public let index: Int
    public let count: Int
    /// The whole file's size in bytes.
    public let size: Int
    /// SHA-256 of the whole file, lowercase hex.
    public let digest: String
    public let data: Data
    /// The chat line the file belongs to: the user's message it goes with, or the answer that named it.
    public let chat: UUID?
    /// The squad (`SquadID`) it was meant for.
    public let squad: String?

    public init(transfer: UUID, name: String, kind: Kind, index: Int, count: Int, size: Int, digest: String, data: Data,
                chat: UUID?, squad: String?) {
        self.transfer = transfer
        self.name = FilePart.safeName(name)
        self.kind = kind
        self.index = index
        self.count = count
        self.size = size
        self.digest = digest
        self.data = data
        self.chat = chat
        self.squad = squad
    }

    /// Bytes per piece: well inside one frame and one iCloud record after sealing and JSON.
    public static let pieceSize = 384 * 1024
    /// The largest file that travels.
    public static let maxSize = 25 * 1024 * 1024
    public static var maxPieces: Int { (maxSize + pieceSize - 1) / pieceSize }

    /// A name without folders, control characters or a leading dot, at most 120 characters, never empty.
    public static func safeName(_ name: String) -> String {
        let last = name.split(whereSeparator: { $0 == "/" || $0 == "\\" }).last.map(String.init) ?? ""
        let clean = String(last.unicodeScalars.filter { !CharacterSet.controlCharacters.contains($0) && $0 != ":" }.map(Character.init))
            .trimmingCharacters(in: CharacterSet(charactersIn: ". ").union(.whitespaces))
        return String((clean.isEmpty ? "file" : clean).suffix(120))
    }

    /// Whether this piece is well formed on its own (the assembler checks that the pieces fit together).
    public var valid: Bool {
        count >= 1 && count <= Self.maxPieces && (0..<count).contains(index) && size >= 1 && size <= Self.maxSize
            && data.count >= 1 && data.count <= Self.pieceSize && digest.count == 64 && digest.allSatisfy(\.isHexDigit)
            && count == (size + Self.pieceSize - 1) / Self.pieceSize
            && (index < count - 1 ? data.count == Self.pieceSize : data.count == size - Self.pieceSize * (count - 1))
    }

    public static func digest(of data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    /// Cuts a file into pieces. Nil when it is empty, too large or unreadable.
    public static func pieces(of file: URL, kind: Kind, chat: UUID?, squad: String?, name: String? = nil, transfer: UUID = UUID()) -> [FilePart]? {
        guard let values = try? file.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey]), values.isRegularFile == true,
              let size = values.fileSize, size >= 1, size <= maxSize,
              let data = try? Data(contentsOf: file, options: .mappedIfSafe), data.count == size else { return nil }
        return pieces(of: data, name: name ?? file.lastPathComponent, kind: kind, chat: chat, squad: squad, transfer: transfer)
    }

    public static func pieces(of data: Data, name: String, kind: Kind, chat: UUID?, squad: String?, transfer: UUID = UUID()) -> [FilePart]? {
        guard !data.isEmpty, data.count <= maxSize else { return nil }
        let digest = digest(of: data)
        let count = (data.count + pieceSize - 1) / pieceSize
        return (0..<count).map { index in
            let start = data.startIndex + index * pieceSize
            let piece = data[start..<min(start + pieceSize, data.endIndex)]
            return FilePart(transfer: transfer, name: name, kind: kind, index: index, count: count, size: data.count,
                            digest: digest, data: Data(piece), chat: chat, squad: squad)
        }
    }
}

/// Puts pieces back together into files in a folder of its own. Pieces may come twice or out of order; a piece that
/// contradicts the others of its file (other name, size, count or digest) drops the whole file. At most a few files
/// are open at once, and one that stops arriving is given up after a while.
public final class FileAssembler: @unchecked Sendable {
    public struct Finished: Equatable, Sendable {
        public let transfer: UUID
        public let file: URL
        public let name: String
        public let kind: FilePart.Kind
        public let chat: UUID?
        public let squad: String?
    }

    public enum Outcome: Equatable, Sendable {
        /// The piece was taken; `received` of `count` pieces are there.
        case partial(received: Int, count: Int)
        case finished(Finished)
        /// The piece was dropped (malformed, contradicting, too many open files, or the whole file did not add up).
        case rejected
    }

    private struct Open {
        let first: FilePart
        let temp: URL
        var received: Set<Int>
        var touched: Date
    }

    private let folder: URL
    private let lock = NSLock()
    private var open = [UUID: Open]()
    /// Files already finished, so a late copy of one of their pieces does not start them again.
    private var done = [UUID: Date]()
    public let maxOpen: Int
    public let patience: TimeInterval

    public init(folder: URL, maxOpen: Int = 4, patience: TimeInterval = 15 * 60) {
        self.folder = folder
        self.maxOpen = maxOpen
        self.patience = patience
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true,
                                                 attributes: [.posixPermissions: 0o700])
    }

    public func add(_ part: FilePart, now: Date = Date()) -> Outcome {
        lock.lock(); defer { lock.unlock() }
        expire(now)
        guard part.valid, done[part.transfer] == nil else { return .rejected }
        var entry: Open
        if let known = open[part.transfer] {
            entry = known
            let first = known.first
            guard first.name == part.name, first.size == part.size, first.count == part.count, first.digest == part.digest,
                  first.kind == part.kind, first.chat == part.chat, first.squad == part.squad else {
                drop(part.transfer)
                return .rejected
            }
        } else {
            guard open.count < maxOpen else { return .rejected }
            let temp = folder.appendingPathComponent(".part-" + part.transfer.uuidString)
            guard FileManager.default.createFile(atPath: temp.path, contents: nil, attributes: [.posixPermissions: 0o600]) else { return .rejected }
            entry = Open(first: part, temp: temp, received: [], touched: now)
        }
        if !entry.received.contains(part.index) {
            guard let handle = try? FileHandle(forWritingTo: entry.temp) else { drop(part.transfer); return .rejected }
            defer { try? handle.close() }
            do {
                try handle.seek(toOffset: UInt64(part.index * FilePart.pieceSize))
                try handle.write(contentsOf: part.data)
            } catch { drop(part.transfer); return .rejected }
            entry.received.insert(part.index)
        }
        entry.touched = now
        open[part.transfer] = entry
        guard entry.received.count == part.count else { return .partial(received: entry.received.count, count: part.count) }
        // All there: the digest decides.
        open[part.transfer] = nil
        guard let data = try? Data(contentsOf: entry.temp), data.count == part.size, FilePart.digest(of: data) == part.digest else {
            try? FileManager.default.removeItem(at: entry.temp)
            return .rejected
        }
        let target = free(part.name)
        do { try FileManager.default.moveItem(at: entry.temp, to: target) } catch {
            try? FileManager.default.removeItem(at: entry.temp)
            return .rejected
        }
        done[part.transfer] = now
        return .finished(Finished(transfer: part.transfer, file: target, name: part.name, kind: part.kind, chat: part.chat, squad: part.squad))
    }

    /// How far an open file is, for a progress bar.
    public func progress(of transfer: UUID) -> Double? {
        lock.lock(); defer { lock.unlock() }
        guard let entry = open[transfer] else { return nil }
        return Double(entry.received.count) / Double(entry.first.count)
    }

    private func drop(_ transfer: UUID) {
        if let entry = open.removeValue(forKey: transfer) { try? FileManager.default.removeItem(at: entry.temp) }
    }

    private func expire(_ now: Date) {
        for (id, entry) in open where now.timeIntervalSince(entry.touched) > patience { drop(id) }
        done = done.filter { now.timeIntervalSince($0.value) < 24 * 3600 }
    }

    /// The name in the folder, numbered when it is taken.
    private func free(_ name: String) -> URL {
        let url = folder.appendingPathComponent(name)
        guard FileManager.default.fileExists(atPath: url.path) else { return url }
        let stem = (name as NSString).deletingPathExtension, ext = (name as NSString).pathExtension
        var number = 2
        while true {
            let candidate = folder.appendingPathComponent(stem + " \(number)" + (ext.isEmpty ? "" : "." + ext))
            if !FileManager.default.fileExists(atPath: candidate.path) { return candidate }
            number += 1
        }
    }
}
