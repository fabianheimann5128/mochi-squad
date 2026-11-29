import AVKit
import AppKit
import QuickLook
import QuickLookThumbnailing
import SwiftUI

/// Session folder of the chat on screen (its outbox), the second place relative paths in an answer are looked up.
private struct SessionFolderKey: EnvironmentKey { static let defaultValue: URL? = nil }
extension EnvironmentValues {
    var sessionFolder: URL? {
        get { self[SessionFolderKey.self] }
        set { self[SessionFolderKey.self] = newValue }
    }
}

/// Remembers resolved files and thumbnails, so scrolling a long history neither checks the disk nor renders a
/// thumbnail twice. A file that is not there yet (an agent names the render it is still writing) is looked up again
/// after a few seconds.
final class PreviewCache: @unchecked Sendable {
    static let shared = PreviewCache()
    private let lock = NSLock()
    private var resolved = [String: (files: [URL], at: Date, complete: Bool)]()
    private let thumbnails = NSCache<NSString, NSImage>()
    private let tables = NSCache<NSString, TableBox>()
    final class TableBox { let value: TablePreview?; init(_ value: TablePreview?) { self.value = value } }

    /// How long an answer whose files were not all found is trusted before the disk is asked again.
    static let retry: TimeInterval = 5

    init() {
        thumbnails.countLimit = 300
        tables.countLimit = 60
    }

    func files(_ mentions: [String], bases: [URL]) async -> [URL] {
        let key = (bases.map(\.path) + ["|"] + mentions).joined(separator: "\n")
        if let hit = cached(key) { return hit }
        let found = await Task.detached(priority: .utility) { FileMentions.files(for: mentions, bases: bases) }.value
        store(key, found, complete: found.count >= min(mentions.count, FileMentions.limit))
        return found
    }

    private func cached(_ key: String) -> [URL]? {
        lock.withLock {
            guard let hit = resolved[key], hit.complete || Date().timeIntervalSince(hit.at) < Self.retry else { return nil }
            return hit.files
        }
    }

    private func store(_ key: String, _ files: [URL], complete: Bool) {
        lock.withLock { resolved[key] = (files, Date(), complete) }
    }

    private func key(_ file: URL, _ extra: String) -> NSString {
        let date = (try? file.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate?.timeIntervalSince1970 ?? 0
        return "\(file.path)|\(date)|\(extra)" as NSString
    }

    func thumbnail(_ file: URL, size: CGSize) async -> NSImage? {
        let name = key(file, "\(Int(size.width))x\(Int(size.height))")
        if let image = thumbnails.object(forKey: name) { return image }
        let scale = await MainActor.run { NSScreen.main?.backingScaleFactor ?? 2 }
        let request = QLThumbnailGenerator.Request(fileAt: file, size: size, scale: scale, representationTypes: .thumbnail)
        guard let image = try? await QLThumbnailGenerator.shared.generateBestRepresentation(for: request).nsImage else { return nil }
        thumbnails.setObject(image, forKey: name)
        return image
    }

    func table(_ file: URL) async -> TablePreview? {
        let name = key(file, "table")
        if let box = tables.object(forKey: name) { return box.value }
        let value = await Task.detached(priority: .utility) { TablePreview.load(file) }.value
        tables.setObject(TableBox(value), forKey: name)
        return value
    }
}

/// Previews of the files an agent answer names, under the answer. Only files that exist are shown.
struct FilePreviewList: View {
    let mentions: [String]
    let bases: [URL]
    @State private var files = [URL]()
    @State private var looking: URL?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(files, id: \.self) { file in
                FilePreview(file: file) { looking = file }
            }
        }
        .quickLookPreview($looking, in: files)
        .task(id: mentions + bases.map(\.path)) {
            files = await PreviewCache.shared.files(mentions, bases: bases)
        }
    }
}

/// One file: the matching preview and, below it, its name with "Quick Look", "Show in Finder" and "Open".
struct FilePreview: View {
    let file: URL
    let quickLook: () -> Void
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            switch FileMentions.kind(of: file) {
            case .image, .pdf: ThumbnailPreview(file: file, open: quickLook)
            case .video: VideoPreview(file: file)
            case .audio: AudioPreview(file: file)
            case .table: TableFilePreview(file: file)
            case .text: TextFilePreview(file: file)
            case .other: EmptyView()
            }
            FileBar(file: file, quickLook: quickLook)
        }
        .focusable()
        .focused($focused)
        .focusEffectDisabled()
        .onKeyPress(.space) { quickLook(); return .handled }
        .contextMenu { FileActions(file: file, quickLook: quickLook) }
    }
}

/// The actions every preview offers. Files that would run something when opened (apps, scripts, installers) are
/// not offered "Open": an agent wrote them, and a click must not start them.
struct FileActions: View {
    let file: URL
    let quickLook: () -> Void
    var body: some View {
        Button(t("Quick Look", "Übersicht"), action: quickLook)
        Button(t("Show in Finder", "Im Finder zeigen")) { NSWorkspace.shared.activateFileViewerSelecting([file]) }
        if FileMentions.mayOpen(file) {
            Button(t("Open", "Öffnen")) { NSWorkspace.shared.open(file) }
        }
    }
}

/// Icon, name and size of the file with its actions as small buttons.
private struct FileBar: View {
    let file: URL
    let quickLook: () -> Void
    @State private var size: String?

    var body: some View {
        HStack(spacing: 8) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: file.path)).resizable().frame(width: 20, height: 20)
            Text(file.lastPathComponent).font(.system(size: 13)).foregroundStyle(Desk.text).lineLimit(1).truncationMode(.middle)
            if let size { Text(size).font(.system(size: 12)).foregroundStyle(Desk.faint).monospacedDigit().fixedSize() }
            Spacer(minLength: 6)
            icon("eye", t("Quick Look (space bar)", "Übersicht (Leertaste)"), quickLook)
            icon("folder", t("Show in Finder", "Im Finder zeigen")) { NSWorkspace.shared.activateFileViewerSelecting([file]) }
            if FileMentions.mayOpen(file) {
                icon("arrow.up.forward.square", t("Open", "Öffnen")) { NSWorkspace.shared.open(file) }
            }
        }
        .padding(.horizontal, 10).frame(height: 36).frame(maxWidth: 420)
        .background(Desk.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Desk.edge) }
        .task(id: file) {
            let bytes = (try? file.resourceValues(forKeys: [.fileSizeKey]))?.fileSize
            size = bytes.map { ByteCountFormatter.string(fromByteCount: Int64($0), countStyle: .file) }
        }
    }

    private func icon(_ symbol: String, _ help: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 13)).foregroundStyle(Desk.dim).frame(width: 26, height: 26).contentShape(Rectangle())
        }.buttonStyle(.press).help(help).accessibilityLabel(help)
    }
}

/// The fitted size for a picture of `size` in the chat: landscape up to 440 wide, portrait (a 9:16 reel) up to 400 high.
func previewFrame(_ size: CGSize, maxWidth: CGFloat = 440, maxHeight: CGFloat = 400) -> CGSize {
    guard size.width > 0, size.height > 0 else { return CGSize(width: maxWidth, height: maxWidth * 9 / 16) }
    let scale = min(maxWidth / size.width, maxHeight / size.height)
    return CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
}

private let previewShape = RoundedRectangle(cornerRadius: 14, style: .continuous)

/// Images and PDFs (first page): a thumbnail; a click opens the large view.
private struct ThumbnailPreview: View {
    let file: URL
    let open: () -> Void
    @State private var image: NSImage?
    @State private var failed = false

    var body: some View {
        Button(action: open) {
            if let image {
                let size = previewFrame(image.size, maxWidth: 360, maxHeight: 300)
                Image(nsImage: image).resizable().aspectRatio(contentMode: .fit).frame(width: size.width, height: size.height)
                    .clipShape(previewShape).overlay { previewShape.strokeBorder(Color.white.opacity(0.12)) }
            } else if !failed {
                previewShape.fill(Desk.card).frame(width: 240, height: 160).overlay { ProgressView().controlSize(.small) }
            }
        }
        .buttonStyle(.press).help(t("Show large", "Groß anzeigen"))
        .task(id: file) {
            image = await PreviewCache.shared.thumbnail(file, size: CGSize(width: 720, height: 600))
            failed = image == nil
        }
    }
}

/// A video: poster frame with a play button. Only a click creates the player, so a long history with many videos
/// stays light. The player has play/pause, scrubbing and full screen; a 9:16 reel keeps its upright shape.
private struct VideoPreview: View {
    let file: URL
    @State private var poster: NSImage?
    @State private var natural: CGSize?
    @State private var player: AVPlayer?

    var body: some View {
        let size = previewFrame(natural ?? poster?.size ?? CGSize(width: 16, height: 9))
        ZStack {
            if let player {
                PlayerView(player: player).frame(width: size.width, height: size.height).clipShape(previewShape)
            } else {
                Button {
                    let fresh = AVPlayer(url: file)
                    player = fresh
                    fresh.play()
                } label: {
                    ZStack {
                        if let poster { Image(nsImage: poster).resizable().aspectRatio(contentMode: .fill) } else { Color.black }
                        Image(systemName: "play.fill").font(.system(size: 22)).foregroundStyle(.white)
                            .frame(width: 54, height: 54).background(.black.opacity(0.55), in: Circle())
                    }
                    .frame(width: size.width, height: size.height).clipShape(previewShape)
                }
                .buttonStyle(.press).help(t("Play", "Abspielen")).accessibilityLabel(t("Play video", "Video abspielen"))
            }
        }
        .overlay { previewShape.strokeBorder(Color.white.opacity(0.12)) }
        .task(id: file) {
            async let image = PreviewCache.shared.thumbnail(file, size: CGSize(width: 880, height: 800))
            natural = await Self.dimensions(file)
            poster = await image
        }
        .onDisappear { player?.pause() }
    }

    /// The upright size of the first video track (rotation applied).
    static func dimensions(_ file: URL) async -> CGSize? {
        let asset = AVURLAsset(url: file)
        guard let track = try? await asset.loadTracks(withMediaType: .video).first,
              let (size, transform) = try? await track.load(.naturalSize, .preferredTransform) else { return nil }
        let turned = size.applying(transform)
        return CGSize(width: abs(turned.width), height: abs(turned.height))
    }
}

/// AVKit's player with its own controls, full screen included.
private struct PlayerView: NSViewRepresentable {
    let player: AVPlayer
    var style: AVPlayerViewControlsStyle = .floating

    func makeNSView(context: Context) -> AVPlayerView {
        let view = AVPlayerView()
        view.player = player
        view.controlsStyle = style
        view.allowsPictureInPicturePlayback = true
        view.showsFullScreenToggleButton = true
        return view
    }
    func updateNSView(_ view: AVPlayerView, context: Context) {
        if view.player !== player { view.player = player }
    }
    static func dismantleNSView(_ view: AVPlayerView, coordinator: ()) { view.player?.pause() }
}

/// Audio: a compact player bar.
private struct AudioPreview: View {
    let file: URL
    @State private var player: AVPlayer?
    var body: some View {
        Group {
            if let player {
                PlayerView(player: player, style: .inline)
            } else {
                Color.clear
            }
        }
        .frame(width: 360, height: 44)
        .background(Desk.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .onAppear { if player == nil { player = AVPlayer(url: file) } }
        .onDisappear { player?.pause() }
    }
}

/// CSV, TSV and XLSX: the first rows and columns as a table that scrolls sideways.
private struct TableFilePreview: View {
    let file: URL
    @State private var table: TablePreview?
    @State private var loaded = false

    var body: some View {
        Group {
            if let table, !table.rows.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    CellGrid(rows: table.rows.map { $0.map { AttributedString($0) } }, font: .system(size: 12.5))
                    if table.more {
                        Text(t("Showing the first rows and columns.", "Gezeigt werden die ersten Zeilen und Spalten."))
                            .font(.system(size: 11.5)).foregroundStyle(Desk.faint)
                    }
                }
                .padding(10).frame(maxWidth: 620, alignment: .leading)
                .background(Desk.incoming, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else if !loaded {
                ProgressView().controlSize(.small).frame(width: 120, height: 40)
            } else {
                // Unreadable workbook: the system's thumbnail of the file instead.
                ThumbnailPreview(file: file) { NSWorkspace.shared.activateFileViewerSelecting([file]) }
            }
        }
        .task(id: file) {
            table = await PreviewCache.shared.table(file)
            loaded = true
        }
    }
}

/// Table cells in a grid that scrolls sideways when it is wider than the bubble; the first row is the header.
/// Used for table files and for Markdown tables in answers.
struct CellGrid: View {
    let rows: [[AttributedString]]
    var font: Font = .system(size: 14)

    var body: some View {
        ScrollView(.horizontal, showsIndicators: true) {
            Grid(alignment: .leading, horizontalSpacing: 0, verticalSpacing: 0) {
                ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                    GridRow {
                        ForEach(Array(row.enumerated()), id: \.offset) { _, cell in
                            Text(cell).font(index == 0 ? font.weight(.semibold) : font)
                                .foregroundStyle(Desk.text).lineLimit(3)
                                .frame(minWidth: 40, maxWidth: 260, alignment: .leading)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.horizontal, 10).padding(.vertical, 6)
                        }
                    }
                    .background(index == 0 ? Color.white.opacity(0.06) : Color.clear)
                    if index < rows.count - 1 { Divider().overlay(Desk.rule) }
                }
            }
            .textSelection(.enabled)
            .overlay { RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Desk.edge) }
            .padding(.bottom, 6)
        }
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
    }
}

/// Markdown, text and code: the first lines, monospaced.
private struct TextFilePreview: View {
    let file: URL
    @State private var head: String?
    static let lines = 12

    var body: some View {
        Group {
            if let head, !head.isEmpty {
                Text(head).font(.system(size: 12, design: .monospaced)).foregroundStyle(Desk.dim).lineSpacing(2)
                    .frame(maxWidth: 560, alignment: .leading).padding(12)
                    .background(Desk.incoming, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .textSelection(.enabled)
            }
        }
        .task(id: file) {
            head = await Task.detached(priority: .utility) { Self.firstLines(of: file) }.value
        }
    }

    nonisolated static func firstLines(of file: URL, count: Int = lines) -> String? {
        guard let handle = try? FileHandle(forReadingFrom: file) else { return nil }
        defer { try? handle.close() }
        guard let data = try? handle.read(upToCount: 8192) else { return nil }
        let text = String(decoding: data, as: UTF8.self)
        var shown = text.components(separatedBy: "\n").prefix(count).map { String($0.prefix(200)) }
        if text.components(separatedBy: "\n").count > count || data.count == 8192 { shown.append("…") }
        return shown.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
