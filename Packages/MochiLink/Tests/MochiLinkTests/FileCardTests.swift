import Foundation
import Testing
@testable import MochiLink

/// 0.3.3: answers that show files on the Mac carry their names to the phone, which shows a card per file.
@Suite struct FileCardTests {
    @Test func fileNamesTravelAndOldLinesStillDecode() throws {
        let line = ChatLine(kind: .coordinator, from: "Mochi", text: "Fertig: `renders/reel-1.mp4`", files: ["reel-1.mp4"])
        let back = try JSONDecoder().decode(ChatLine.self, from: JSONEncoder().encode(line))
        #expect(back.files == ["reel-1.mp4"])
        // A line from an older Mac has no files; an empty list is not sent at all.
        let old = ChatLine(kind: .coordinator, from: "Mochi", text: "Hallo")
        let json = String(decoding: try JSONEncoder().encode(old), as: UTF8.self)
        #expect(!json.contains("files"))
        #expect(try JSONDecoder().decode(ChatLine.self, from: Data(json.utf8)).files == nil)
        #expect(ChatLine(kind: .coordinator, from: "M", text: "x", files: []).files == nil)
        // At most eight names, each short.
        let many = ChatLine(kind: .coordinator, from: "M", text: "x", files: (0..<20).map { "\($0)" + String(repeating: "a", count: 300) + ".png" })
        #expect(many.files?.count == ChatLine.maxFiles && many.files?.allSatisfy { $0.count <= 200 } == true)
    }
}
