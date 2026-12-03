import Darwin
import Foundation

/// File access for the website preview that follows no links at all: every path component is opened with
/// O_NOFOLLOW relative to the folder above it, and the file that is checked is the very file that is read or written.
/// An agent that swaps a folder for a link between a check and a read (or a write) gets nothing.
enum Confined {
    /// The bytes of a regular file at `parts` below `root`, at most `limit` bytes. A path that names a folder reads
    /// that folder's index.html. Nil for links anywhere on the way, hidden names, non-regular files, too large files.
    static func read(_ parts: [String], root: URL, limit: Int) -> (data: Data, name: String)? {
        guard parts.allSatisfy(Self.plain) else { return nil }
        var fd = open(root.path, O_RDONLY | O_DIRECTORY | O_CLOEXEC)
        guard fd >= 0 else { return nil }
        var names = parts
        var index = 0
        while true {
            if index == names.count {
                // The path ended on a folder: its index page, opened the same way.
                names.append("index.html")
            }
            let next = openat(fd, names[index], O_RDONLY | O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK)
            close(fd)
            guard next >= 0 else { return nil }
            fd = next
            var info = stat()
            guard fstat(fd, &info) == 0 else { close(fd); return nil }
            let kind = info.st_mode & S_IFMT
            if kind == S_IFDIR {
                index += 1
                if index > 40 { close(fd); return nil }
                continue
            }
            guard index == names.count - 1, kind == S_IFREG, info.st_size >= 0, Int(info.st_size) <= limit else { close(fd); return nil }
            let handle = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
            guard let data = try? handle.read(upToCount: limit + 1) ?? Data(), data.count <= limit else { return nil }
            return (data, names[index])
        }
    }

    /// A name that is neither empty, hidden, a parent reference nor carrying a separator or NUL.
    static func plain(_ name: String) -> Bool {
        !name.isEmpty && !name.hasPrefix(".") && !name.contains("/") && !name.contains("\0")
    }

    /// A folder made inside `base` without following links, kept open: files are created in it relative to that
    /// open folder, never by path, so replacing the folder by a link afterwards changes nothing.
    final class Folder {
        private let fd: Int32
        let names: [String]

        fileprivate init(fd: Int32, names: [String]) { self.fd = fd; self.names = names }
        deinit { close(fd) }

        /// Writes a new file (never an existing one, never through a link). False when that is not possible.
        @discardableResult func write(_ name: String, _ data: Data) -> Bool {
            guard Confined.plain(name) else { return false }
            let file = openat(fd, name, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, 0o644)
            guard file >= 0 else { return false }
            let handle = FileHandle(fileDescriptor: file, closeOnDealloc: true)
            do { try handle.write(contentsOf: data); return true } catch { return false }
        }
    }

    /// Opens `parts` below `base`, creating missing folders, refusing links and anything that is not a folder. The
    /// last component is always made new (a number is added if the name is taken), so two runs never share it.
    static func makeFolder(_ parts: [String], in base: URL) -> Folder? {
        guard !parts.isEmpty, parts.dropLast().allSatisfy({ $0 == ".mochi-squad" || plain($0) }), plain(parts.last!) else { return nil }
        var fd = open(base.path, O_RDONLY | O_DIRECTORY | O_CLOEXEC)
        guard fd >= 0 else { return nil }
        for (position, part) in parts.enumerated() {
            var name = part
            if position == parts.count - 1 {
                var attempt = 1
                while mkdirat(fd, name, 0o755) != 0 {
                    guard errno == EEXIST, attempt < 50 else { close(fd); return nil }
                    attempt += 1
                    name = "\(part)-\(attempt)"
                }
            } else if mkdirat(fd, name, 0o755) != 0, errno != EEXIST {
                close(fd); return nil
            }
            let next = openat(fd, name, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)
            close(fd)
            guard next >= 0 else { return nil }
            fd = next
            if position == parts.count - 1 { return Folder(fd: fd, names: Array(parts.dropLast()) + [name]) }
        }
        close(fd)
        return nil
    }
}
