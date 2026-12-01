import Sparkle
import SwiftUI

/// Updates through Sparkle, with Mochi Squad's own face: when a new version is out, a small round button with a "1"
/// appears in the rail above the plan gauge. A click asks once, kindly, with Yes and No; Yes downloads, installs and
/// restarts the app. Sparkle still does the checking, the download and the signature check: every update must carry
/// the signature of the release key whose public half is in Info.plist (SUPublicEDKey), or it is refused.
/// Copies without that key, and test copies with another bundle id, never look (a test copy can show a pretend
/// update with the launch argument `-MochiDemoUpdate`, which downloads and installs nothing).
@MainActor final class Updates: NSObject, ObservableObject {
    enum Phase: Equatable {
        /// Nothing to do, or a new version waits for the user's word (`version` says which).
        case idle
        /// The user asked "Check for Updates…" and the answer is not in yet.
        case looking
        case downloading(Double?)
        case unpacking(Double)
        /// Sparkle swaps the app and starts it again.
        case installing
        case upToDate
        case failed(String)
    }

    static let shared = Updates()
    /// How often the app looks, besides at launch (Sparkle's shortest interval).
    static let interval: TimeInterval = 60 * 60
    private static let waitingKey = "updateWaiting"

    @Published private(set) var phase: Phase = .idle
    /// The new version, while one waits; the badge shows as long as this is set.
    @Published private(set) var version: String?
    /// What is new in it, a few lines from the release (may be empty).
    @Published private(set) var notes = [String]()
    @Published var showSheet = false
    @Published private(set) var canCheck = false

    private var updater: SPUUpdater?
    private var observation: NSKeyValueObservation?
    /// Sparkle's question "install this version?", until the user answers it.
    private var choose: ((SPUUserUpdateChoice) -> Void)?
    private var cancelStep: (() -> Void)?
    /// The user said yes: everything up to the restart runs without asking again.
    private var agreed = false
    private var expected: UInt64 = 0
    private var received: UInt64 = 0
    private let demo: Bool

    init(arguments: [String] = ProcessInfo.processInfo.arguments, bundle: Bundle = .main) {
        let real = Self.official(bundle)
        demo = !real && arguments.contains("-MochiDemoUpdate")
        super.init()
        if demo {
            version = "9.9"
            notes = [t("A whiteboard that draws along while you talk", "Ein Whiteboard, das mitzeichnet, während du sprichst"),
                     t("More shapes, hats and eyes for your Mochis", "Mehr Formen, Hüte und Augen für deine Mochis")]
            canCheck = true
            return
        }
        guard real else { return }
        // A version noted earlier that is installed by now no longer counts.
        if let waiting = UserDefaults.standard.string(forKey: Self.waitingKey) {
            if Self.newer(waiting, than: Feedback.appVersion) { version = waiting } else { UserDefaults.standard.removeObject(forKey: Self.waitingKey) }
        }
        let updater = SPUUpdater(hostBundle: bundle, applicationBundle: bundle, userDriver: self, delegate: nil)
        self.updater = updater
        do {
            try updater.start()
            updater.automaticallyChecksForUpdates = true
            updater.updateCheckInterval = Self.interval
            observation = updater.observe(\.canCheckForUpdates, options: [.initial, .new]) { [weak self] updater, _ in
                let ready = updater.canCheckForUpdates
                Task { @MainActor in self?.canCheck = ready }
            }
            // Right at launch too, so a version released since the last start shows within seconds.
            DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak updater] in
                if updater?.sessionInProgress == false { updater?.checkForUpdatesInBackground() }
            }
        } catch {
            self.updater = nil
        }
    }

    var available: Bool { updater != nil || demo }
    var waiting: Bool { version != nil }
    var busy: Bool {
        switch phase {
        case .downloading, .unpacking, .installing: return true
        default: return false
        }
    }

    /// "Check for Updates…" in the app menu: looks now and shows the answer.
    func check() {
        guard !busy else { showSheet = true; return }
        if demo { phase = .idle; showSheet = true; return }
        guard let updater, updater.canCheckForUpdates else { return }
        phase = .looking
        showSheet = true
        updater.checkForUpdates()
    }

    /// The badge in the rail.
    func open() {
        if case .failed = phase { phase = .idle }
        showSheet = true
    }

    /// "Yes": download, install, restart.
    func install() {
        agreed = true
        if demo { return pretend() }
        if let choose {
            self.choose = nil
            phase = .downloading(nil)
            choose(.install)
        } else if let updater, updater.canCheckForUpdates {
            // Sparkle's question was put away earlier (an earlier "No"): ask it again; the answer goes straight on.
            phase = .downloading(nil)
            updater.checkForUpdates()
        } else {
            agreed = false
            phase = .failed(t("A check is running right now. Try again in a moment.", "Gerade läuft schon eine Prüfung. Versuch es gleich noch einmal."))
        }
    }

    /// "No": the window closes; the badge stays, so the update is one click away whenever the user wants it.
    func later() {
        showSheet = false
        agreed = false
        if busy, let cancelStep { self.cancelStep = nil; cancelStep() }
        if let choose { self.choose = nil; choose(.dismiss) }
        if !busy { phase = .idle }
    }

    /// For pictures of the dialog in tests (kept in release builds too, so the tests compile against them).
    func showForPreview(_ phase: Phase) { self.phase = phase }

    /// Only the downloaded app looks for updates: it carries the update key under the app's identifier and is not
    /// marked as self-built (install.sh marks every copy signed without a Developer ID, as setup.sh builds it).
    nonisolated static func official(_ bundle: Bundle) -> Bool {
        let key = bundle.object(forInfoDictionaryKey: "SUPublicEDKey") as? String ?? ""
        let selfBuilt = bundle.object(forInfoDictionaryKey: "MochiSelfBuilt") as? Bool ?? false
        return !key.isEmpty && bundle.bundleIdentifier == "dev.mochisquad.app" && !selfBuilt
    }

    /// Whether version a is newer than b ("1.10" > "1.9").
    nonisolated static func newer(_ a: String, than b: String) -> Bool {
        a.compare(b, options: .numeric) == .orderedDescending
    }

    /// The release's own lines (list items, else sentences) as plain text; at most four.
    nonisolated static func lines(fromHTML html: String?) -> [String] {
        guard let html, !html.isEmpty else { return [] }
        func plain(_ text: String) -> String {
            var text = text.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
            for (code, sign) in ["&amp;": "&", "&lt;": "<", "&gt;": ">", "&quot;": "\"", "&#39;": "'", "&nbsp;": " "] {
                text = text.replacingOccurrences(of: code, with: sign)
            }
            return text.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression).trimmingCharacters(in: .whitespaces)
        }
        var items = [String]()
        let pattern = try? NSRegularExpression(pattern: "<li[^>]*>(.*?)</li>", options: [.caseInsensitive, .dotMatchesLineSeparators])
        let range = NSRange(html.startIndex..., in: html)
        pattern?.enumerateMatches(in: html, range: range) { match, _, _ in
            if let match, let found = Range(match.range(at: 1), in: html) { items.append(plain(String(html[found]))) }
        }
        if items.isEmpty {
            items = html.replacingOccurrences(of: "<(br|/p|/h[1-6])[^>]*>", with: "\n", options: [.regularExpression, .caseInsensitive])
                .components(separatedBy: "\n").map(plain)
        }
        return Array(items.filter { $0.count > 2 && !$0.hasPrefix("#") }.prefix(4))
    }

    private func note(_ version: String?) {
        self.version = version
        if let version { UserDefaults.standard.set(version, forKey: Self.waitingKey) } else { UserDefaults.standard.removeObject(forKey: Self.waitingKey) }
    }

    /// The test copy's pretend run: the same steps, nothing downloaded or installed.
    private func pretend() {
        Task { @MainActor in
            for step in 0...20 {
                phase = .downloading(Double(step) / 20)
                try? await Task.sleep(for: .milliseconds(110))
                guard agreed else { phase = .idle; return }
            }
            phase = .unpacking(1)
            try? await Task.sleep(for: .milliseconds(500))
            phase = .installing
            try? await Task.sleep(for: .seconds(2))
            agreed = false
            phase = .idle
            showSheet = false
        }
    }
}

// MARK: Sparkle asks, Mochi Squad shows

extension Updates: SPUUserDriver {
    func show(_ request: SPUUpdatePermissionRequest, reply: @escaping (SUUpdatePermissionResponse) -> Void) {
        // Info.plist already says yes to checking (SUEnableAutomaticChecks); no profile is ever sent.
        reply(SUUpdatePermissionResponse(automaticUpdateChecks: true, sendSystemProfile: false))
    }

    func showUserInitiatedUpdateCheck(cancellation: @escaping () -> Void) {
        if !agreed { phase = .looking }
    }

    func showUpdateFound(with appcastItem: SUAppcastItem, state: SPUUserUpdateState, reply: @escaping (SPUUserUpdateChoice) -> Void) {
        note(appcastItem.displayVersionString)
        notes = Self.lines(fromHTML: appcastItem.itemDescription)
        if agreed {
            phase = .downloading(nil)
            reply(.install)
            return
        }
        if phase == .looking { phase = .idle }
        if state.userInitiated {
            choose = reply
            showSheet = true
        } else {
            // Found in the background: only the badge, no window over the user's work. Sparkle's session ends here,
            // so the hourly checks go on; "Yes" asks Sparkle again and goes straight through.
            reply(.dismiss)
        }
    }

    func showUpdateReleaseNotes(with downloadData: SPUDownloadData) {}
    func showUpdateReleaseNotesFailedToDownloadWithError(_ error: any Error) {}

    func showUpdateNotFoundWithError(_ error: any Error, acknowledgement: @escaping () -> Void) {
        acknowledgement()
        note(nil)
        notes = []
        agreed = false
        phase = showSheet ? .upToDate : .idle
    }

    func showUpdaterError(_ error: any Error, acknowledgement: @escaping () -> Void) {
        acknowledgement()
        // A failed check in the background stays silent; the next one comes within the hour.
        if showSheet || agreed {
            phase = .failed(t("The update did not go through. Check the internet connection and try again.",
                              "Das Update hat nicht geklappt. Prüf die Internetverbindung und versuch es noch einmal."))
        } else {
            phase = .idle
        }
        agreed = false
        choose = nil
        cancelStep = nil
    }

    func showDownloadInitiated(cancellation: @escaping () -> Void) {
        cancelStep = cancellation
        expected = 0
        received = 0
        phase = .downloading(nil)
    }

    func showDownloadDidReceiveExpectedContentLength(_ expectedContentLength: UInt64) {
        expected = expectedContentLength
        received = 0
    }

    func showDownloadDidReceiveData(ofLength length: UInt64) {
        received += length
        phase = .downloading(expected > 0 ? min(1, Double(received) / Double(expected)) : nil)
    }

    func showDownloadDidStartExtractingUpdate() {
        cancelStep = nil
        phase = .unpacking(0)
    }

    func showExtractionReceivedProgress(_ progress: Double) { phase = .unpacking(progress) }

    func showReady(toInstallAndRelaunch reply: @escaping (SPUUserUpdateChoice) -> Void) {
        if agreed {
            phase = .installing
            reply(.install)
        } else {
            // Downloaded earlier without a yes in this run: wait for one.
            choose = reply
            phase = .idle
        }
    }

    func showInstallingUpdate(withApplicationTerminated applicationTerminated: Bool, retryTerminatingApplication: @escaping () -> Void) {
        phase = .installing
    }

    func showUpdateInstalledAndRelaunched(_ relaunched: Bool, acknowledgement: @escaping () -> Void) {
        acknowledgement()
        note(nil)
        phase = .idle
    }

    func showUpdateInFocus() { showSheet = true }

    func dismissUpdateInstallation() {
        choose = nil
        cancelStep = nil
        switch phase {
        case .failed, .upToDate, .installing: break
        default: phase = .idle
        }
        agreed = false
    }
}

/// "Check for Updates…" in the app menu, right below "About".
struct UpdateMenuItem: View {
    @ObservedObject var updates = Updates.shared

    var body: some View {
        if updates.available {
            Button(t("Check for Updates…", "Nach Updates suchen …")) { updates.check() }.disabled(!updates.canCheck)
        }
    }
}
