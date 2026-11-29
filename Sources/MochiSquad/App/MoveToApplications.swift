import AppKit
import Darwin

/// Where the app was started from. Sparkle cannot update a copy on a disk image, on a read-only volume, in Downloads
/// or in a translocated folder (macOS runs a downloaded app from a random read-only place until it is moved), so at
/// launch the app offers to move itself into the Applications folder. It asks once per place and never for admin rights.
enum LaunchPlace: Equatable {
    case applications, diskImage, readOnly, downloads, translocated, elsewhere

    /// Updates cannot work from here: worth offering the move.
    var shouldMove: Bool { self != .applications && self != .elsewhere }

    /// Pure: from the bundle's path and what is known about its volume. `home` is the user's home folder.
    static func classify(_ path: String, home: String, readOnlyVolume: Bool, diskImage: Bool) -> LaunchPlace {
        let path = (path as NSString).standardizingPath
        let home = (home as NSString).standardizingPath
        if path.contains("/AppTranslocation/") { return .translocated }
        if diskImage { return .diskImage }
        if readOnlyVolume { return path.hasPrefix("/Volumes/") ? .diskImage : .readOnly }
        if path.hasPrefix(home + "/Downloads/") { return .downloads }
        if path.hasPrefix("/Applications/") || path.hasPrefix(home + "/Applications/") { return .applications }
        return .elsewhere
    }
}

enum AppMover {
    /// The place this copy runs from, with the facts read from the system.
    static func currentPlace(bundle: URL = Bundle.main.bundleURL) -> LaunchPlace {
        let values = try? bundle.resourceValues(forKeys: [.volumeIsReadOnlyKey, .volumeURLKey])
        let volume = values?.volume?.path ?? "/"
        return LaunchPlace.classify(bundle.path, home: NSHomeDirectory(), readOnlyVolume: values?.volumeIsReadOnly == true,
                                    diskImage: volume.hasPrefix("/Volumes/") && mountedImages().contains(volume))
    }

    /// Mount points of attached disk images (hdiutil info).
    static func mountedImages() -> Set<String> {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/hdiutil")
        process.arguments = ["info", "-plist"]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return [] }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return mountPoints(fromHdiutil: data)
    }

    static func mountPoints(fromHdiutil data: Data) -> Set<String> {
        guard let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let images = plist["images"] as? [[String: Any]] else { return [] }
        return Set(images.flatMap { ($0["system-entities"] as? [[String: Any]] ?? []).compactMap { $0["mount-point"] as? String } })
    }

    /// The path the user started, also for a translocated copy (Security's SecTranslocateCreateOriginalPathForURL);
    /// nil when it cannot be told.
    static func originalPath(of bundle: URL) -> String? {
        guard bundle.path.contains("/AppTranslocation/") else { return bundle.path }
        typealias Original = @convention(c) (CFURL, UnsafeMutablePointer<Unmanaged<CFError>?>?) -> Unmanaged<CFURL>?
        guard let library = dlopen("/System/Library/Frameworks/Security.framework/Security", RTLD_LAZY),
              let symbol = dlsym(library, "SecTranslocateCreateOriginalPathForURL") else { return nil }
        let function = unsafeBitCast(symbol, to: Original.self)
        return (function(bundle as CFURL, nil)?.takeRetainedValue() as URL?)?.path
    }

    /// /Applications when the user may write there without an admin prompt (and replace an older copy), else ~/Applications.
    static func destination(fileManager fm: FileManager = .default, home: String = NSHomeDirectory(), name: String) -> URL {
        let system = URL(fileURLWithPath: "/Applications", isDirectory: true)
        let old = system.appendingPathComponent(name)
        let replaceable = !fm.fileExists(atPath: old.path) || fm.isWritableFile(atPath: old.path)
        if fm.isWritableFile(atPath: system.path), replaceable { return system }
        return URL(fileURLWithPath: home, isDirectory: true).appendingPathComponent("Applications", isDirectory: true)
    }

    /// Copies the app into `folder` (as `name`). An older copy there goes to the Trash, and comes back if the new one
    /// cannot be put in its place. Returns the new copy. Nothing outside the bundle is touched, the user data neither.
    @discardableResult
    static func install(_ source: URL, into folder: URL, name: String, fileManager fm: FileManager = .default,
                        trash: (URL) throws -> URL? = { url in
                            var result: NSURL?
                            try FileManager.default.trashItem(at: url, resultingItemURL: &result)
                            return result as URL?
                        }) throws -> URL {
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        let target = folder.appendingPathComponent(name)
        // Copy next to the target first: the old copy goes only once the new one is complete.
        let staging = folder.appendingPathComponent("." + name + ".moving-" + UUID().uuidString)
        try fm.copyItem(at: source, to: staging)
        var trashed: URL?
        do {
            if fm.fileExists(atPath: target.path) { trashed = try trash(target) }
            try fm.moveItem(at: staging, to: target)
        } catch {
            try? fm.removeItem(at: staging)
            if let trashed, !fm.fileExists(atPath: target.path) { try? fm.moveItem(at: trashed, to: target) }
            throw error
        }
        // The copy was checked by Gatekeeper when it opened; without the mark it is not translocated again.
        removeQuarantine(target)
        return target
    }

    private static func removeQuarantine(_ app: URL) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/xattr")
        process.arguments = ["-dr", "com.apple.quarantine", app.path]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try? process.run()
        process.waitUntilExit()
    }

    private static let askedKey = "MoveToApplicationsAsked"

    /// At launch: offer the move once per place the app was started from.
    @MainActor static func offerIfNeeded() {
        let bundle = Bundle.main.bundleURL
        let place = currentPlace(bundle: bundle)
        guard place.shouldMove else { return }
        let key = originalPath(of: bundle) ?? "translocated"
        var asked = UserDefaults.standard.stringArray(forKey: askedKey) ?? []
        guard !asked.contains(key) else { return }
        asked.append(key)
        UserDefaults.standard.set(Array(asked.suffix(20)), forKey: askedKey)

        let alert = NSAlert()
        alert.messageText = t("Move Mochi Squad to the Applications folder?", "Mochi Squad in den Programme-Ordner verschieben?")
        alert.informativeText = t("Then updates work automatically.", "Dann funktionieren Updates automatisch.")
        alert.addButton(withTitle: t("Move", "Verschieben"))
        alert.addButton(withTitle: t("Not now", "Nicht jetzt"))
        let answer: (NSApplication.ModalResponse) -> Void = { response in
            guard response == .alertFirstButtonReturn else { return }
            move(bundle, original: originalPath(of: bundle), fromImage: place == .diskImage || key.hasPrefix("/Volumes/"))
        }
        if let window = NSApp.windows.first(where: { $0.canBecomeMain && $0.isVisible }) {
            alert.beginSheetModal(for: window, completionHandler: answer)
        } else {
            answer(alert.runModal())
        }
    }

    @MainActor private static func move(_ bundle: URL, original: String?, fromImage: Bool) {
        let name = bundle.lastPathComponent
        var target: URL?
        var failure: Error?
        for folder in [destination(name: name), URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Applications", isDirectory: true)] {
            do { target = try install(bundle, into: folder, name: name); break } catch { failure = error }
        }
        guard let target else {
            let alert = NSAlert()
            alert.messageText = t("Mochi Squad could not be moved", "Mochi Squad ließ sich nicht verschieben")
            alert.informativeText = (failure?.localizedDescription ?? "") + "\n\n"
                + t("Drag Mochi Squad into the Applications folder in the Finder instead.", "Zieh Mochi Squad stattdessen im Finder in den Programme-Ordner.")
            alert.runModal()
            return
        }
        // A helper waits until this copy has quit (two copies at once would get in each other's way), opens the new
        // one and then ejects the disk image this one came from.
        let volume = fromImage ? original.flatMap(volumeRoot) : nil
        let script = "while kill -0 \"$1\" 2>/dev/null; do sleep 0.3; done; /usr/bin/open \"$2\"; "
            + "if [ -n \"$3\" ]; then sleep 1; /usr/bin/hdiutil detach \"$3\" -quiet || true; fi"
        let helper = Process()
        helper.executableURL = URL(fileURLWithPath: "/bin/sh")
        helper.arguments = ["-c", script, "sh", String(ProcessInfo.processInfo.processIdentifier), target.path, volume ?? ""]
        helper.standardOutput = FileHandle.nullDevice
        helper.standardError = FileHandle.nullDevice
        do { try helper.run() } catch { NSWorkspace.shared.open(target.deletingLastPathComponent()); return }
        NSApp.terminate(nil)
    }

    /// "/Volumes/Mochi Squad" for "/Volumes/Mochi Squad/Mochi Squad.app".
    static func volumeRoot(_ path: String) -> String? {
        let parts = (path as NSString).standardizingPath.split(separator: "/", omittingEmptySubsequences: true)
        guard parts.count >= 2, parts[0] == "Volumes" else { return nil }
        return "/Volumes/" + parts[1]
    }
}
