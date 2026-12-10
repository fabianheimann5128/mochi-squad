import Foundation
import Testing
@testable import MochiSquad

/// First run, Mac conventions and accessibility (launch audit 41-47, 50, 52): "Let's go" waits for a signed-in
/// program, the plan needed is named, the Dock changes only on the user's choice and only from the Applications
/// folder, ⌘, opens the settings, the dictation hint opens System Settings, and switches have a name for VoiceOver.
@MainActor @Suite(.language(.en)) struct OnboardingWave2Tests {
    private static let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    private static func source(_ path: String) throws -> String {
        try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    private static func status(claude: (Bool, Bool), codex: (Bool, Bool)) -> ClientStatus {
        ClientStatus(claude: .init(installed: claude.0, loggedIn: claude.1, path: "", detail: ""),
                     codex: .init(installed: codex.0, loggedIn: codex.1, path: "", detail: ""), accounts: nil, plans: nil)
    }

    @Test func letsGoWaitsForAProgramThatIsInstalledAndSignedIn() {
        #expect(Onboarding.notReady(nil) != nil)
        let nothing = Onboarding.notReady(Self.status(claude: (false, false), codex: (false, false)))
        #expect(nothing?.contains("Install") == true)
        let signedOut = Onboarding.notReady(Self.status(claude: (true, false), codex: (false, false)))
        #expect(signedOut?.contains("Sign in") == true)
        #expect(Onboarding.notReady(Self.status(claude: (true, true), codex: (false, false))) == nil)
        #expect(Onboarding.notReady(Self.status(claude: (false, false), codex: (true, true))) == nil)
    }

    @Test func theFinishButtonIsBlockedAndTheWayOutSaysMochiCannotWorkYet() throws {
        let text = try Self.source("Sources/MochiSquad/UI/Onboarding.swift")
        #expect(text.contains(".disabled(missing != nil)"))
        #expect(text.contains("Set up later; Mochi cannot work until then"))
        // A first look that fails (no status) must not lock the setup: the way out follows the look, not its result.
        #expect(text.contains("if missing != nil, looked {"))
        #expect(!text.contains("if missing != nil, status != nil {"))
    }

    @Test func thePlanNeededIsNamedWithLinks() throws {
        let hint = Onboarding.planHint
        for plan in ["Claude Pro", "Max", "ChatGPT Plus", "Pro"] { #expect(hint.contains(plan)) }
        let parsed = try AttributedString(markdown: hint)
        let links = parsed.runs.compactMap(\.link).map(\.absoluteString)
        #expect(links == ["https://claude.com/pricing", "https://chatgpt.com/pricing"])
    }

    @Test func theDockChangesOnlyForACopyInTheApplicationsFolder() {
        let app = URL(fileURLWithPath: "/Applications/Mochi Squad.app")
        #expect(Dock.allowed(.applications, bundle: app))
        for place in [LaunchPlace.diskImage, .readOnly, .downloads, .translocated, .elsewhere] {
            #expect(!Dock.allowed(place, bundle: app))
        }
        #expect(!Dock.allowed(.applications, bundle: URL(fileURLWithPath: "/Applications/mochi")))
        // A translocated or mounted copy never counts as the Applications folder.
        let home = "/Users/me"
        #expect(LaunchPlace.classify("/private/var/folders/x/AppTranslocation/ABC/d/Mochi Squad.app", home: home, readOnlyVolume: true, diskImage: false) == .translocated)
        #expect(LaunchPlace.classify("/Volumes/Mochi Squad/Mochi Squad.app", home: home, readOnlyVolume: true, diskImage: true) == .diskImage)
        #expect(LaunchPlace.classify(home + "/Applications/Mochi Squad.app", home: home, readOnlyVolume: false, diskImage: false) == .applications)
    }

    @Test func theDockIsNeverChangedWithoutTheUsersTick() throws {
        let text = try Self.source("Sources/MochiSquad/UI/Onboarding.swift")
        #expect(text.contains("@State private var keepInDock = false"))
        #expect(!text.contains("@State private var keepInDock = true"))
        let app = try Self.source("Sources/MochiSquad/App/MochiSquadApp.swift")
        #expect(app.contains("guard canKeep, !containsApp else { return }"))
    }

    @Test func commandCommaOpensTheSettings() throws {
        let app = try Self.source("Sources/MochiSquad/App/MochiSquadApp.swift")
        #expect(app.contains("CommandGroup(replacing: .appSettings)"))
        #expect(app.contains(".keyboardShortcut(\",\", modifiers: .command)"))
        #expect(app.contains("state.navigation.showSettings = true"))
    }

    @Test func aMissingPermissionOffersTheRightPageOfSystemSettings() {
        #expect(SpeechInput.microphonePane.absoluteString == "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone")
        #expect(SpeechInput.speechPane.absoluteString == "x-apple.systempreferences:com.apple.preference.security?Privacy_SpeechRecognition")
        let speech = SpeechInput()
        speech.issue = "no microphone"
        speech.privacyPane = SpeechInput.microphonePane
        // Another problem afterwards never keeps the button of the earlier one.
        speech.issue = "something else"
        #expect(speech.privacyPane == nil)
    }

    /// Every switch without a visible label gets a name VoiceOver reads, a few lines below it at most.
    @Test func everyUnlabelledSwitchHasAnAccessibilityLabel() throws {
        let folder = Self.root.appendingPathComponent("Sources/MochiSquad/UI")
        var missing = [String]()
        for name in try FileManager.default.contentsOfDirectory(atPath: folder.path) where name.hasSuffix(".swift") {
            let lines = try String(contentsOf: folder.appendingPathComponent(name), encoding: .utf8).components(separatedBy: "\n")
            for (index, line) in lines.enumerated() where line.contains("Toggle(\"\",") {
                let following = lines[index..<min(lines.count, index + 9)].joined(separator: "\n")
                if following.contains("labelsHidden()") && !following.contains("accessibilityLabel") { missing.append("\(name):\(index + 1)") }
            }
        }
        #expect(missing.isEmpty, "Switches without a name: \(missing)")
    }

    @Test func theUnderTheHoodButtonHasAName() throws {
        let text = try Self.source("Sources/MochiSquad/UI/ChatView.swift")
        #expect(text.contains(".accessibilityLabel(t(\"Under the hood\", \"Unter der Haube\"))"))
    }

    @Test func theSetupSaysMochiNotCoordinator() throws {
        let text = try Self.source("Sources/MochiSquad/UI/Onboarding.swift")
        #expect(!text.contains("Koordinator"))
    }
}
