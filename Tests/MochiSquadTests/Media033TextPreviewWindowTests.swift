import AppKit
import Foundation
import SwiftUI
import Testing
import Vision
@testable import MochiSquad

/// The preview of a Markdown file under an answer, in two separate steps (finding C06): first the file is found,
/// allowed and read (no interface involved), then the card shows what was read. The card's own loading runs in
/// tasks of low priority, which under the load of the full run can take a long while; the test waits for the
/// recognised text and reads the picture again whenever it changed.
@Suite(.serialized) @MainActor struct Media033TextPreviewWindowTests {
    static let sample = "Friendly preview sample"

    /// A Markdown file in the answer's folder: found by the cache, previewed without asking, its first line read.
    @Test func aMarkdownDocumentIsFoundAndRead() async throws {
        let (directory, checked) = try await Self.file()
        defer { try? FileManager.default.removeItem(at: directory) }
        #expect(FileMentions.kind(of: checked) == .text)
        #expect(PreviewBudget.automatic(checked))
        let head = await PreviewCache.shared.text(checked)
        #expect(head?.contains(Self.sample) == true, "read: \(head ?? "nil")")
    }

    /// A real window without activation. OCR examines the generated test window bitmap only.
    @Test func aMarkdownDocumentDisplaysItsFirstLines() async throws {
        let (directory, checked) = try await Self.file()
        defer { try? FileManager.default.removeItem(at: directory) }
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

        // The card draws its file bar at once and its text once the low-priority reading is done, which under the
        // load of the full run can take long. The picture is taken every 100 ms; text recognition (slow, and itself
        // a load) runs only when the picture changed, and the test waits until the text is recognised: the semantic
        // result, not a fixed number of tries. Every change is noted with its time for the failure message.
        let clock = ContinuousClock()
        let began = clock.now
        var lines = [String]()
        var last: CGImage?
        var drawn: Data?
        var changes = [String]()
        repeat {
            view.layoutSubtreeIfNeeded()
            let image = try Self.picture(of: view, frame)
            let pixels = Self.pixels(of: image)
            if pixels != drawn {
                drawn = pixels
                last = image
                lines = try await Self.recognize(image)
                changes.append("\(clock.now - began): \(lines)")
                if lines.contains(where: { $0.contains(Self.sample.lowercased()) }) { break }
            }
            try await Task.sleep(for: .milliseconds(100))
        } while clock.now - began < .seconds(90)
        let seen = lines.contains { $0.contains(Self.sample.lowercased()) }
        if !seen, let last { Self.keep(last) }
        #expect(seen, "pictures recognised: \(changes.joined(separator: " | "))")
    }

    /// The test file, resolved and checked by the cache as in the chat (the card shows a file the cache resolved for
    /// this answer).
    private static func file() async throws -> (URL, URL) {
        let fm = FileManager.default
        let directory = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try fm.createDirectory(at: directory, withIntermediateDirectories: true)
        let file = directory.appendingPathComponent("notes.md")
        try Data(sample.utf8).write(to: file)
        let found = await PreviewCache.shared.files(["notes.md"], bases: [directory.resolvingSymlinksInPath()])
        return (directory, try #require(found.first))
    }

    /// The raw pixels of a picture, to see whether the view drew anything new.
    private static func pixels(of image: CGImage) -> Data? {
        image.dataProvider?.data as Data?
    }

    private static func picture(of view: NSView, _ frame: NSRect) throws -> CGImage {
        let bitmap = try #require(view.bitmapImageRepForCachingDisplay(in: frame))
        view.cacheDisplay(in: frame, to: bitmap)
        return try #require(bitmap.cgImage)
    }

    /// Text recognition on a background thread.
    nonisolated private static func recognize(_ image: CGImage) async throws -> [String] {
        try await Task.detached(priority: .userInitiated) {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["en-US"]
            request.usesLanguageCorrection = false
            try VNImageRequestHandler(cgImage: image).perform([request])
            return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string.lowercased() }
        }.value
    }

    /// On failure the last picture stays in the temporary folder as evidence.
    private static func keep(_ image: CGImage) {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("markdown-preview-failure-\(UUID().uuidString).png")
        if let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) {
            try? data.write(to: url)
            print("markdown preview picture kept at", url.path)
        }
    }
}
