import Foundation
import Testing
@testable import MochiSquad

/// First setup (0.3.3 review): no blocking process while SwiftUI builds the form, a clear folder error, and a
/// coordinator that runs with the program the user is signed in to.
@MainActor @Suite struct Onboarding033Tests {
    /// Switching the language rebuilt the form, and its initial state ran xcode-select and waited for it inside the
    /// layout pass (SIGABRT). The check now runs in a task.
    @Test func theToolsCheckIsNotPartOfTheFormsInitialState() throws {
        let source = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/MochiSquad/UI/Onboarding.swift")
        let text = try String(contentsOf: source, encoding: .utf8)
        #expect(!text.contains("= !AppPaths.pythonAvailable"))
        #expect(text.contains("Task.detached(priority: .userInitiated) { AppPaths.pythonAvailable }"))
    }

    @Test func aFileInTheWayIsNamed() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("onboarding-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let blocked = root.appendingPathComponent("Mochi Squad")
        try Data("x".utf8).write(to: blocked)
        #expect(Onboarding.folderProblem(blocked)?.isEmpty == false)
        #expect(Onboarding.folderProblem(root.appendingPathComponent("Neu")) == nil)
        #expect(Onboarding.folderProblem(root) == nil)
    }

    @Test func theFirstCoordinatorPrefersASignedInProgram() {
        #expect(Workspace.coordinatorProvider(claude: (true, false), codex: (true, true)) == .codex)
        #expect(Workspace.coordinatorProvider(claude: (true, true), codex: (true, true)) == .claude)
        #expect(Workspace.coordinatorProvider(claude: (true, false), codex: (true, false)) == .claude)
        #expect(Workspace.coordinatorProvider(claude: (false, false), codex: (true, false)) == .codex)
        #expect(Workspace.coordinatorProvider(claude: (false, false), codex: (false, false)) == .claude)
    }
}

/// Dictation never goes to Apple's servers on its own (0.3.3 review, macOS 26 fallback).
@Suite struct DictationPrivacyTests {
    @Test func theServerIsUsedOnlyWhenAllowed() {
        #expect(DictationSetup.legacy(supportsOnDevice: true, serverAllowed: false) == .onDevice)
        #expect(DictationSetup.legacy(supportsOnDevice: false, serverAllowed: false) == .unavailable)
        #expect(DictationSetup.legacy(supportsOnDevice: false, serverAllowed: true) == .server)
        #expect(DictationSetup.legacy(supportsOnDevice: true, serverAllowed: true) == .server)
        #expect(AppSettings().serverDictation == nil)
    }
}

/// App data stays private also where an older version left wider rights (0.3.3 review).
@Suite struct PrivateDataTests {
    @Test func existingFilesAndFoldersBecomePrivate() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("private-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o755])
        defer { try? FileManager.default.removeItem(at: root) }
        let file = root.appendingPathComponent("agents.json")
        try Data("[]".utf8).write(to: file)
        _ = chmod(file.path, 0o644)
        try JSONFile.write(Data("[1]".utf8), to: file)
        func mode(_ url: URL) throws -> Int { try (FileManager.default.attributesOfItem(atPath: url.path)[.posixPermissions] as? NSNumber)?.intValue ?? -1 }
        #expect(try mode(file) == 0o600)
        AppPaths.directory(root)
        #expect(try mode(root) == 0o700)
    }
}

/// Smaller fixes from the 0.3.3 review: chat menu limits, cue labels, folder paths.
@MainActor @Suite struct SmallFixTests {
    @Test func aCutTaskSaysSo() {
        let long = String(repeating: "a", count: MessageLimits.routine) + "Freigabe abwarten"
        let taken = MessageLimits.cut(long, to: MessageLimits.routine)
        #expect(taken.text.count == MessageLimits.routine && taken.notice != nil)
        #expect(MessageLimits.cut("kurz", to: MessageLimits.routine).notice == nil)
    }

    @Test func appCuesHaveAShortLabel() {
        L10n.language = .de
        defer { L10n.language = .en }
        let cue = RelayedMessage.appPrefix + "Alex has just set up Mochi Squad and finished the tour. Greet Alex."
        #expect(RelayedMessage.cueLabel(cue, agent: "Nori") == "Nori begrüßt dich")
        #expect(RelayedMessage.cueLabel("Hallo", agent: "Nori") == nil)
    }

    @Test func nestedFoldersShowTheirRealPath() {
        #expect(shownFolderPath(URL(fileURLWithPath: "/Users/me/chats/Berichte/Juli"), home: "/Users/me") == "~/chats/Berichte/Juli")
        #expect(shownFolderPath(URL(fileURLWithPath: "/Volumes/Platte/Squad"), home: "/Users/me") == "/Volumes/Platte/Squad")
    }
}
