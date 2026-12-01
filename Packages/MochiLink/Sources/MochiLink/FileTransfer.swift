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

    /// Decoded the same way it is made: a piece from the other side whose name is not already one safe file name
    /// (a folder, a colon, a control character …) is not read at all (finding B04), rather than carried on unchanged.
    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let name = try values.decode(String.self, forKey: .name)
        guard Self.isSafeName(name) else {
            throw DecodingError.dataCorruptedError(forKey: .name, in: values, debugDescription: "Not a single safe file name")
        }
        self.init(transfer: try values.decode(UUID.self, forKey: .transfer), name: name, kind: try values.decode(Kind.self, forKey: .kind),
                  index: try values.decode(Int.self, forKey: .index), count: try values.decode(Int.self, forKey: .count),
                  size: try values.decode(Int.self, forKey: .size), digest: try values.decode(String.self, forKey: .digest),
                  data: try values.decode(Data.self, forKey: .data), chat: try values.decodeIfPresent(UUID.self, forKey: .chat),
                  squad: try values.decodeIfPresent(String.self, forKey: .squad))
    }

    /// True for a name `safeName` leaves as it is: one file name, nothing to strip.
    public static func isSafeName(_ name: String) -> Bool { !name.isEmpty && safeName(name) == name }

    /// A name without folders, control characters or a leading dot, at most 120 characters, never empty.
    public static func safeName(_ name: String) -> String {
        let last = name.split(whereSeparator: { $0 == "/" || $0 == "\\" }).last.map(String.init) ?? ""
        let clean = String(last.unicodeScalars.filter { !CharacterSet.controlCharacters.contains($0) && $0 != ":" }.map(Character.init))
            .trimmingCharacters(in: CharacterSet(charactersIn: ". ").union(.whitespaces))
        return String((clean.isEmpty ? "file" : clean).suffix(120))
    }

    /// Whether this piece is well formed on its own (the assembler checks that the pieces fit together).
    public var valid: Bool {
        Self.isSafeName(name) && count >= 1 && count <= Self.maxPieces && (0..<count).contains(index) && size >= 1 && size <= Self.maxSize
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
        Self.clearLeftovers(in: folder)
    }

    /// Pieces of files a previous run of the app was putting together cannot be finished: nobody knows them any more
    /// (finding B48). They go at the start, with the empty folders finished files leave behind once they are taken
    /// away. One assembler per folder.
    static func clearLeftovers(in folder: URL) {
        let manager = FileManager.default
        guard let items = try? manager.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.isDirectoryKey]) else { return }
        for item in items where item.lastPathComponent.hasPrefix(".part-") { try? manager.removeItem(at: item) }
        removeEmptyBoxes(in: folder)
    }

    /// The folders of finished files whose file was taken away (moved or deleted) by now.
    public static func removeEmptyBoxes(in folder: URL) {
        let manager = FileManager.default
        guard let items = try? manager.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.isDirectoryKey]) else { return }
        for item in items where UUID(uuidString: item.lastPathComponent) != nil
            && (try? item.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true
            && (try? manager.contentsOfDirectory(atPath: item.path).isEmpty) == true {
            try? manager.removeItem(at: item)
        }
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
        // Checked again right before it is written, and placed by an id of its own: the folder is named by a random
        // id made here, the name is only the file's last part inside it (finding B04).
        guard let target = place(part.name) else {
            try? FileManager.default.removeItem(at: entry.temp)
            return .rejected
        }
        do { try FileManager.default.moveItem(at: entry.temp, to: target) } catch {
            try? FileManager.default.removeItem(at: entry.temp)
            try? FileManager.default.removeItem(at: target.deletingLastPathComponent())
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

    /// Where a finished file goes: `<folder>/<new random id>/<name>`, never anywhere else. Nil for a name that is not
    /// one safe file name, or a place that would not lie inside the folder.
    func place(_ name: String) -> URL? {
        guard FilePart.isSafeName(name) else { return nil }
        let box = folder.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let target = box.appendingPathComponent(name, isDirectory: false)
        let root = folder.standardizedFileURL.path + "/"
        guard target.standardizedFileURL.path.hasPrefix(root),
              target.deletingLastPathComponent().standardizedFileURL == box.standardizedFileURL,
              (try? FileManager.default.createDirectory(at: box, withIntermediateDirectories: false,
                                                       attributes: [.posixPermissions: 0o700])) != nil else { return nil }
        return target
    }
}
