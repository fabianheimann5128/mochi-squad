import AppKit
import Darwin
import Security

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
        // Only a confirmed disk image counts as one (it is ejected after the move); another read-only volume is left mounted.
        if diskImage { return .diskImage }
        if readOnlyVolume { return .readOnly }
        if path.hasPrefix(home + "/Downloads/") { return .downloads }
        if path.hasPrefix("/Applications/") || path.hasPrefix(home + "/Applications/") { return .applications }
        return .elsewhere
    }
}

/// What a bundle is: its id, version and the team that signed it. Used to decide whether an existing copy in the
/// Applications folder may be replaced.
struct BundleIdentity: Equatable {
    var id: String?
    var version: String?
    var team: String?

    init(id: String?, version: String?, team: String?) { self.id = id; self.version = version; self.team = team }

    init(_ bundle: URL) {
        let info = NSDictionary(contentsOf: bundle.appendingPathComponent("Contents/Info.plist")) as? [String: Any]
        id = info?["CFBundleIdentifier"] as? String
        version = info?["CFBundleShortVersionString"] as? String
        team = Self.team(of: bundle)
    }

    /// The team id in the code signature, nil when unsigned or ad hoc.
    static func team(of bundle: URL) -> String? {
        var code: SecStaticCode?
        guard SecStaticCodeCreateWithPath(bundle as CFURL, [], &code) == errSecSuccess, let code else { return nil }
        var info: CFDictionary?
        guard SecCodeCopySigningInformation(code, SecCSFlags(rawValue: kSecCSSigningInformation), &info) == errSecSuccess,
              let values = info as? [String: Any] else { return nil }
        return values[kSecCodeInfoTeamIdentifier as String] as? String
    }

    /// Valid signature of the whole bundle (all architectures, nested code, strict) by the given team.
    static func validlySigned(_ bundle: URL, team: String) -> Bool {
        var code: SecStaticCode?
        guard SecStaticCodeCreateWithPath(bundle as CFURL, [], &code) == errSecSuccess, let code else { return false }
        let flags = SecCSFlags(rawValue: kSecCSCheckAllArchitectures | kSecCSCheckNestedCode | kSecCSStrictValidate)
        guard SecStaticCodeCheckValidity(code, flags, nil) == errSecSuccess else { return false }
        return Self.team(of: bundle) == team
    }

    var isMochi: Bool { id?.hasPrefix("dev.mochisquad.") == true }
}

/// Whether the copy at the target may be replaced by this one.
enum ReplaceDecision: Equatable {
    case nothingThere, replace, foreign, newer(String)

    /// Pure: only a Mochi Squad bundle signed by the same team (both unsigned counts as the same for builds of
    /// one's own) and not newer than this copy is replaced. Anything else stays where it is.
    static func decide(existing: BundleIdentity?, own: BundleIdentity) -> ReplaceDecision {
        guard let existing else { return .nothingThere }
        guard existing.isMochi, existing.team == own.team else { return .foreign }
        if let theirs = existing.version, let mine = own.version, Self.newer(theirs, than: mine) { return .newer(theirs) }
        return .replace
    }

    /// "0.3.10" is newer than "0.3.9".
    static func newer(_ a: String, than b: String) -> Bool {
        let left = a.split(separator: ".").map { Int($0) ?? 0 }, right = b.split(separator: ".").map { Int($0) ?? 0 }
        for index in 0..<max(left.count, right.count) {
            let x = index < left.count ? left[index] : 0, y = index < right.count ? right[index] : 0
            if x != y { return x > y }
        }
        return false
    }
}

/// Why a move did not happen, in words for the user.
struct MoveRefusal: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

enum AppMover {
    /// The name the app always gets in the Applications folder, whatever the copy that runs is called.
    static let targetName = AppPaths.appName + ".app"
    /// The place this copy runs from, with the facts read from the system.
    static func currentPlace(bundle: URL = Bundle.main.bundleURL) -> LaunchPlace {
        let values = try? bundle.resourceValues(forKeys: [.volumeIsReadOnlyKey, .volumeURLKey])
        let volume = values?.volume?.path ?? "/"
        return LaunchPlace.classify(bundle.path, home: NSHomeDirectory(), readOnlyVolume: values?.volumeIsReadOnly == true,
                                    diskImage: isDiskImage(volume))
    }

    /// Is this mount point one of an attached disk image (hdiutil info)?
    static func isDiskImage(_ volume: String) -> Bool {
        volume.hasPrefix("/Volumes/") && mountedImages().contains(volume)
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

    /// The check for an existing copy at the target: replaced only when ReplaceDecision says so.
    static func identityCheck(own: BundleIdentity) -> (URL) throws -> Void {
        { existing in
            switch ReplaceDecision.decide(existing: BundleIdentity(existing), own: own) {
            case .nothingThere, .replace: return
            case .foreign:
                throw MoveRefusal(message: t("\(existing.path) is not a Mochi Squad from the same developer, so it was left alone.",
                                             "\(existing.path) ist kein Mochi Squad desselben Entwicklers und bleibt darum unverändert."))
            case .newer(let version):
                throw MoveRefusal(message: t("A newer Mochi Squad (\(version)) is already at \(existing.path). Open that one instead.",
                                             "Unter \(existing.path) liegt schon ein neueres Mochi Squad (\(version)). Öffne stattdessen dieses."))
            }
        }
    }

    /// Copies the app into `folder` (as `name`). An existing copy there must pass `check` (see identityCheck); it then
    /// goes to the Trash, and comes back if the new one cannot be put in its place. `verify` decides about the new copy
    /// (its signature); only then is the quarantine mark removed. Returns the new copy. Nothing outside the bundle is
    /// touched, the user data neither.
    @discardableResult
    static func install(_ source: URL, into folder: URL, name: String, fileManager fm: FileManager = .default,
                        check: (URL) throws -> Void = { _ in },
                        verify: (URL) -> Bool = { _ in false },
                        trash: (URL) throws -> URL? = { url in
                            var result: NSURL?
                            try FileManager.default.trashItem(at: url, resultingItemURL: &result)
                            return result as URL?
                        }) throws -> URL {
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        let target = folder.appendingPathComponent(name)
        // The copy the check allowed to replace, by its identity on disk (nil: nothing was there).
        let checked: NSObject?
        if fm.fileExists(atPath: target.path) { try check(target); checked = identity(of: target) } else { checked = nil }
        // Copy next to the target first: the old copy goes only once the new one is complete.
        let staging = folder.appendingPathComponent("." + name + ".moving-" + UUID().uuidString)
        try fm.copyItem(at: source, to: staging)
        var trashed: URL?
        do {
            // Copying takes a while: whatever is at the target now must still be the very copy that was checked. One
            // that appeared meanwhile, or replaced it (another installation), is not put in the Trash unchecked.
            if fm.fileExists(atPath: target.path) {
                if checked == nil || identity(of: target) != checked { try check(target) }
                trashed = try trash(target)
            }
            try fm.moveItem(at: staging, to: target)
        } catch {
            try? fm.removeItem(at: staging)
            if let trashed, !fm.fileExists(atPath: target.path) { try? fm.moveItem(at: trashed, to: target) }
            throw error
        }
        // Without the mark the copy is not translocated again; it is removed only when the copy's own signature checks
        // out. Otherwise the mark stays, and Gatekeeper checks the copy when it opens.
        if verify(target) { removeQuarantine(target) }
        return target
    }

    /// The item's identity on its volume (stays the same across renames, changes when another item takes the place).
    static func identity(of url: URL) -> NSObject? {
        var fresh = url
        fresh.removeAllCachedResourceValues()
        return (try? fresh.resourceValues(forKeys: [.fileResourceIdentifierKey]))?.fileResourceIdentifier as? NSObject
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

        let target = destination(name: targetName).appendingPathComponent(targetName)
        let alert = NSAlert()
        alert.messageText = t("Move Mochi Squad to the Applications folder?", "Mochi Squad in den Programme-Ordner verschieben?")
        alert.informativeText = t("Then updates work automatically. Mochi Squad will be at \(target.path).",
                                  "Dann funktionieren Updates automatisch. Mochi Squad liegt danach unter \(target.path).")
            + (FileManager.default.fileExists(atPath: target.path)
               ? t(" The copy there is replaced only if it is an older Mochi Squad; it goes to the Trash.",
                   " Die Kopie dort wird nur ersetzt, wenn sie ein älteres Mochi Squad ist; sie kommt in den Papierkorb.") : "")
        alert.addButton(withTitle: t("Move", "Verschieben"))
        alert.addButton(withTitle: t("Not now", "Nicht jetzt"))
        let answer: (NSApplication.ModalResponse) -> Void = { response in
            guard response == .alertFirstButtonReturn else { return }
            // Ejected later only if this is a confirmed disk image, never another volume.
            let original = originalPath(of: bundle)
            let image = place == .diskImage || (place == .translocated && original.flatMap(volumeRoot).map(isDiskImage) == true)
            move(bundle, original: original, fromImage: image)
        }
        if let window = NSApp.windows.first(where: { $0.canBecomeMain && $0.isVisible }) {
            alert.beginSheetModal(for: window, completionHandler: answer)
        } else {
            answer(alert.runModal())
        }
    }

    @MainActor private static func move(_ bundle: URL, original: String?, fromImage: Bool) {
        let name = targetName
        let own = BundleIdentity(bundle)
        var target: URL?
        var failure: Error?
        let folders = [destination(name: name), URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Applications", isDirectory: true)]
        for folder in folders {
            do {
                target = try install(bundle, into: folder, name: name, check: identityCheck(own: own),
                                     verify: { copy in own.team.map { BundleIdentity.validlySigned(copy, team: $0) } ?? false })
                break
            } catch let refusal as MoveRefusal {
                // Another app or a newer copy at the target: nothing is replaced, and no second place is tried.
                failure = refusal
                break
            } catch { failure = error }
        }
        guard let target else {
            let alert = NSAlert()
            alert.messageText = t("Mochi Squad could not be moved", "Mochi Squad ließ sich nicht verschieben")
            alert.informativeText = (failure?.localizedDescription ?? "") + "\n\n"
                + (failure is MoveRefusal ? "" : t("Drag Mochi Squad into the Applications folder in the Finder instead.", "Zieh Mochi Squad stattdessen im Finder in den Programme-Ordner."))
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
