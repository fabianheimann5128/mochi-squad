import AppKit
import Foundation
import SwiftUI
import Testing
import Vision
@testable import MochiSquad

@Suite(.serialized) @MainActor struct Media033TextPreviewWindowTests {
    /// A real window without activation. OCR examines the generated test window bitmap only.
    @Test func aMarkdownDocumentDisplaysItsFirstLines() async throws {
        let fm = FileManager.default
        let directory = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try fm.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: directory) }
        let file = directory.appendingPathComponent("notes.md")
        try Data("Friendly preview sample".utf8).write(to: file)
        // As in the chat: the card shows a file the cache resolved and checked for this answer.
        let found = await PreviewCache.shared.files(["notes.md"], bases: [directory.resolvingSymlinksInPath()])
        let checked = try #require(found.first)
        _ = NSApplication.shared
        let frame = NSRect(x: 0, y: 0, width: 460, height: 160)
        let panel = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        defer { panel.orderOut(nil) }
        panel.isReleasedWhenClosed = false
        panel.ignoresMouseEvents = true
        panel.setFrameOrigin(NSPoint(x: -10000, y: -10000))
        let view = NSHostingView(rootView: FilePreview(file: checked, quickLook: {})
            .frame(width: frame.width, height: frame.height)
            .background(Desk.canvas)
            .environment(\.colorScheme, .dark))
        view.frame = frame
        panel.contentView = view
        panel.orderBack(nil)
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: .seconds(15))
        var lines = [String]()
        repeat {
            try await Task.sleep(for: .milliseconds(160))
            view.layoutSubtreeIfNeeded()
            let bitmap = try #require(view.bitmapImageRepForCachingDisplay(in: frame))
            view.cacheDisplay(in: frame, to: bitmap)
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["en-US"]
            request.usesLanguageCorrection = false
            let image = try #require(bitmap.cgImage)
            try VNImageRequestHandler(cgImage: image).perform([request])
            lines = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string.lowercased() }
            if lines.contains(where: { $0.contains("friendly preview sample") }) { break }
        } while clock.now < deadline
        #expect(lines.contains { $0.contains("friendly preview sample") })
    }
}
