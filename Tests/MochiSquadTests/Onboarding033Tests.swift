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
