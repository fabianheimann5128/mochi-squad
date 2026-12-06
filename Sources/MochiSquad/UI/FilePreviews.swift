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

private struct FileActionsShownKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues {
    var fileActionsShown: Bool {
        get { self[FileActionsShownKey.self] }
        set { self[FileActionsShownKey.self] = newValue }
    }
}

/// Which file a preview was made for: device and inode of the resolved path. A file renamed and replaced by another
/// one under the same name has a different identity, so a card drawn earlier never acts on the new content.
struct FileIdentity: Equatable, Sendable {
    let device: Int64, inode: UInt64

    init?(_ file: URL) {
        var info = stat()
        guard lstat(file.path, &info) == 0, (info.st_mode & S_IFMT) == S_IFREG else { return nil }
        device = Int64(info.st_dev)
        inode = UInt64(info.st_ino)
    }
}

/// Limits for the automatic previews, so a long history with large or remote media stays light: big files, huge
/// pictures, files on network volumes and cloud files that are not downloaded get a preview only on request.
enum PreviewBudget {
    static let maxImageBytes = 150 * 1024 * 1024
    static let maxPixels = 120_000_000
    static let maxThumbnailCost = 96 * 1024 * 1024

    /// Why a file gets no automatic preview, or nil when it may get one.
    static func automatic(_ file: URL) -> Bool {
        let keys: Set<URLResourceKey> = [.fileSizeKey, .volumeIsLocalKey, .isUbiquitousItemKey, .ubiquitousItemDownloadingStatusKey]
        guard let values = try? file.resourceValues(forKeys: keys) else { return false }
        if values.volumeIsLocal == false { return false }
        if values.isUbiquitousItem == true, values.ubiquitousItemDownloadingStatus != .current { return false }
        let kind = FileMentions.kind(of: file)
        if kind == .image || kind == .pdf, let size = values.fileSize, size > maxImageBytes { return false }
        if kind == .image, let pixels = pixels(file), pixels > maxPixels { return false }
        return true
    }

    /// Width × height of a picture from its header, without decoding it.
    static func pixels(_ file: URL) -> Int? {
        guard let source = CGImageSourceCreateWithURL(file as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int, let height = properties[kCGImagePropertyPixelHeight] as? Int
        else { return nil }
        return width.multipliedReportingOverflow(by: height).overflow ? .max : width * height
    }
}

/// At most a few previews are rendered at the same time (Quick Look thumbnails, video posters, tables).
actor PreviewGate {
    static let shared = PreviewGate(width: 3)
    private let width: Int
    private var running = 0
    private var waiting = [CheckedContinuation<Void, Never>]()
    init(width: Int) { self.width = width }

    func run<T: Sendable>(_ work: @Sendable () async -> T) async -> T {
        if running >= width { await withCheckedContinuation { waiting.append($0) } } else { running += 1 }
        defer { if waiting.isEmpty { running -= 1 } else { waiting.removeFirst().resume() } }
        return await work()
    }
}

/// Remembers resolved files and thumbnails, so scrolling a long history neither checks the disk nor renders a
/// thumbnail twice. A file that is not there yet (an agent names the render it is still writing) is looked up again
/// after a few seconds. Every hit is checked against the file's identity: a renamed or replaced file drops the hit.
final class PreviewCache: @unchecked Sendable {
    static let shared = PreviewCache()
    /// Posted when a shown file turned out to be gone or replaced; the lists look their files up again.
    static let changed = Notification.Name("dev.mochisquad.preview-changed")

    private struct Entry { let files: [URL]; let at: Date; let complete: Bool }
    private struct Known { let identity: FileIdentity; let bases: [URL] }
    private let lock = NSLock()
    private var resolved = [String: Entry]()
    private var known = [String: Known]()
    private let thumbnails = NSCache<NSString, NSImage>()
    private let tables = NSCache<NSString, TableBox>()
    final class TableBox { let value: TablePreview?; init(_ value: TablePreview?) { self.value = value } }

    /// How long an answer whose files were not all found is trusted before the disk is asked again.
    static let retry: TimeInterval = 5
    /// At most this many resolved answers and checked files are remembered; the oldest go first.
    static let maxEntries = 400, maxKnown = 2_000

    init() {
        thumbnails.countLimit = 300
        thumbnails.totalCostLimit = PreviewBudget.maxThumbnailCost
        tables.countLimit = 60
    }

    func files(_ mentions: [String], bases: [URL]) async -> [URL] { await lookup(mentions, bases: bases).files }

    /// The files of an answer and whether all it names were found.
    func lookup(_ mentions: [String], bases: [URL]) async -> (files: [URL], complete: Bool) {
        let key = (bases.map(\.path) + ["|"] + mentions).joined(separator: "\n")
        if let hit = cached(key) { return hit }
        let found = await Task.detached(priority: .utility) { () -> [(URL, FileIdentity)] in
            FileMentions.files(for: mentions, bases: bases).compactMap { file in FileIdentity(file).map { (file, $0) } }
        }.value
        let complete = found.count >= min(mentions.count, FileMentions.limit)
        store(key, found, bases: bases, complete: complete)
        return (found.map(\.0), complete)
    }

    private func cached(_ key: String) -> (files: [URL], complete: Bool)? {
        lock.withLock {
            guard let hit = resolved[key], hit.complete || Date().timeIntervalSince(hit.at) < Self.retry else { return nil }
            // A file renamed, removed or replaced since: the hit is stale and the disk is asked again.
            guard hit.files.allSatisfy({ file in known[file.path].map { FileIdentity(file) == $0.identity } ?? false }) else {
                resolved[key] = nil
                return nil
            }
            return (hit.files, hit.complete)
        }
    }

    private func store(_ key: String, _ found: [(URL, FileIdentity)], bases: [URL], complete: Bool) {
        lock.withLock {
            for (file, identity) in found { known[file.path] = Known(identity: identity, bases: bases) }
            resolved[key] = Entry(files: found.map(\.0), at: Date(), complete: complete)
            if resolved.count > Self.maxEntries {
                for old in resolved.sorted(by: { $0.value.at < $1.value.at }).prefix(resolved.count - Self.maxEntries) { resolved[old.key] = nil }
            }
            if known.count > Self.maxKnown {
                let used = Set(resolved.values.flatMap { $0.files.map(\.path) })
                known = known.filter { used.contains($0.key) }
            }
        }
    }

    /// Forgets every resolved answer (the locks changed); the lists look their files up again.
    func forgetResolved() {
        lock.withLock { resolved.removeAll() }
        Task { @MainActor in NotificationCenter.default.post(name: Self.changed, object: nil) }
    }

    /// Is the file still the one that was checked: the same path resolves to it inside the same folders, it is
    /// still allowed and it has the same identity? Called before every action and every read of its content. A file
    /// that fails is forgotten, and the lists are told to look again.
    func verify(_ file: URL) -> Bool {
        let record = lock.withLock { known[file.path] }
        guard let record, FileMentions.resolve(file.path, bases: record.bases) == file, FileIdentity(file) == record.identity else {
            lock.withLock {
                known[file.path] = nil
                resolved = resolved.filter { !$0.value.files.contains(file) }
            }
            Task { @MainActor in NotificationCenter.default.post(name: Self.changed, object: nil) }
            return false
        }
        return true
    }

    private func key(_ file: URL, _ extra: String) -> NSString {
        let date = (try? file.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate?.timeIntervalSince1970 ?? 0
        let identity = FileIdentity(file).map { "\($0.device):\($0.inode)" } ?? "-"
        return "\(file.path)|\(identity)|\(date)|\(extra)" as NSString
    }

    func thumbnail(_ file: URL, size: CGSize) async -> NSImage? {
        guard verify(file) else { return nil }
        let name = key(file, "\(Int(size.width))x\(Int(size.height))")
        if let image = thumbnails.object(forKey: name) { return image }
        let scale = await MainActor.run { NSScreen.main?.backingScaleFactor ?? 2 }
        let request = QLThumbnailGenerator.Request(fileAt: file, size: size, scale: scale, representationTypes: .thumbnail)
        let image = await PreviewGate.shared.run { try? await QLThumbnailGenerator.shared.generateBestRepresentation(for: request).nsImage }
        guard let image else { return nil }
        let cost = Int(image.size.width * scale) * Int(image.size.height * scale) * 4
        thumbnails.setObject(image, forKey: name, cost: cost)
        return image
    }

    func table(_ file: URL) async -> TablePreview? {
        guard verify(file) else { return nil }
        let name = key(file, "table")
        if let box = tables.object(forKey: name) { return box.value }
        let value = await PreviewGate.shared.run { await Task.detached(priority: .utility) { TablePreview.load(file) }.value }
        tables.setObject(TableBox(value), forKey: name)
        return value
    }

    /// The first lines of a text file, checked like every other read.
    func text(_ file: URL) async -> String? {
        guard verify(file) else { return nil }
        return await Task.detached(priority: .utility) { TextHead.firstLines(of: file) }.value
    }
}

/// Previews of the files an agent answer names, under the answer. Only files that exist are shown. While some named
/// files are missing (an agent names a render it is still writing), the list looks again for a while.
struct FilePreviewList: View {
    let mentions: [String]
    let bases: [URL]
    @State private var files = [Card]()
    @State private var looking: URL?
    @State private var round = 0
    /// How long a list keeps looking for files that are not there yet.
    static let patience: TimeInterval = 120
    /// How often a shown file is checked for a new version once all were found.
    static let recheck: TimeInterval = 3

    /// A card is its file in one version: when the file is replaced (another identity) or written again (another
    /// date or size), the card gets a new identity, and its preview, size and actions are built anew.
    struct Card: Hashable, Identifiable {
        let file: URL
        let revision: String
        var id: Self { self }
        init(_ file: URL) {
            self.file = file
            var info = stat()
            revision = lstat(file.path, &info) == 0
                ? "\(info.st_dev):\(info.st_ino):\(info.st_mtimespec.tv_sec).\(info.st_mtimespec.tv_nsec):\(info.st_size)" : "-"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(files) { card in
                FilePreview(file: card.file) { if PreviewCache.shared.verify(card.file) { looking = card.file } }
            }
        }
        .quickLookPreview($looking, in: files.map(\.file))
        .task(id: mentions + bases.map(\.path) + [String(round)]) {
            let started = Date()
            while !Task.isCancelled {
                let found = await PreviewCache.shared.lookup(mentions, bases: bases)
                let cards = found.files.map(Card.init)
                if cards != files { files = cards }
                let waiting = !found.complete && Date().timeIntervalSince(started) < Self.patience
                // Once everything is found, the shown files are still looked at now and then: a replaced or rewritten
                // file never keeps showing its old content (a replaced one also fails the cache's identity check).
                try? await Task.sleep(for: .seconds(waiting ? PreviewCache.retry + 0.5 : Self.recheck))
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: PreviewCache.changed)) { _ in
            if looking.map({ !PreviewCache.shared.verify($0) }) == true { looking = nil }
            round += 1
        }
    }
}

/// One file: the matching preview, and beside it a slim column of round buttons ("Quick Look", "Show in Finder",
/// "Open", whiteboard) that shows while the pointer is over the file or it has the focus. Name and size are in the
/// tooltip, not in a bar. A file without a preview (or one only loaded on request) is a small chip with its name.
struct FilePreview: View {
    let file: URL
    let quickLook: () -> Void
    @FocusState private var focused: Bool
    @State private var allowed: Bool?
    @State private var hovering = false
    @State private var size: String?
    /// Pictures of the chat (ChatSnapshot) show the buttons without a pointer.
    @Environment(\.fileActionsShown) private var alwaysShown

    private var kind: FileMentions.Kind { FileMentions.kind(of: file) }

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Group {
                if allowed == true, kind != .other {
                    switch kind {
                    case .image, .pdf: ThumbnailPreview(file: file, open: quickLook)
                    case .video: VideoPreview(file: file)
                    case .audio: AudioPreview(file: file)
                    case .table: TableFilePreview(file: file, quickLook: quickLook)
                    case .text: TextFilePreview(file: file)
                    case .other: EmptyView()
                    }
                } else if allowed != nil {
                    FileChip(file: file, quickLook: quickLook, loadPreview: allowed == false && kind != .other ? { allowed = true } : nil)
                }
            }
            .help(file.lastPathComponent + (size.map { " · " + $0 } ?? ""))
            FileActionRail(file: file, quickLook: quickLook)
                .opacity(hovering || focused || alwaysShown ? 1 : 0)
                .animation(.easeOut(duration: 0.12), value: hovering || focused)
        }
        .fixedSize(horizontal: false, vertical: true)
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
        .focusable()
        .focused($focused)
        .focusEffectDisabled()
        .onKeyPress(.space) { quickLook(); return .handled }
        .contextMenu { FileActions(file: file, quickLook: quickLook) }
        .task(id: file) {
            allowed = await Task.detached(priority: .utility) { PreviewBudget.automatic(file) }.value
            let bytes = (try? file.resourceValues(forKeys: [.fileSizeKey]))?.fileSize
            size = bytes.map { ByteCountFormatter.string(fromByteCount: Int64($0), countStyle: .file) }
        }
    }
}

/// A file without a picture: its icon and name in a quiet chip; a click shows it large. For large or remote files the
/// chip also offers to load the preview.
private struct FileChip: View {
    let file: URL
    let quickLook: () -> Void
    var loadPreview: (() -> Void)?

    var body: some View {
        HStack(spacing: 8) {
            Button(action: quickLook) {
                HStack(spacing: 8) {
                    Image(nsImage: NSWorkspace.shared.icon(forFile: file.path)).resizable().frame(width: 18, height: 18)
                    Text(file.lastPathComponent).font(.system(size: 13)).foregroundStyle(Desk.text).lineLimit(1).truncationMode(.middle)
                }
            }.buttonStyle(.press)
            if let loadPreview {
                Button(t("Load preview", "Vorschau laden"), action: loadPreview)
                    .buttonStyle(.link).font(.system(size: 12.5))
                    .help(t("This file is large, on a network volume or not downloaded yet, so it is not previewed on its own.",
                            "Diese Datei ist groß, liegt auf einem Netzlaufwerk oder ist noch nicht geladen, darum gibt es die Vorschau nur auf Wunsch."))
            }
        }
        .padding(.horizontal, 10).frame(height: 34).frame(maxWidth: 360, alignment: .leading)
        .background(Desk.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Desk.edge) }
    }
}

/// The actions of a file as small round buttons in a column, beside its preview.
private struct FileActionRail: View {
    let file: URL
    let quickLook: () -> Void
    @Environment(\.openOnBoard) private var openOnBoard

    var body: some View {
        VStack(spacing: 6) {
            button("eye", t("Quick Look (space bar)", "Übersicht (Leertaste)"), quickLook)
            if FileMentions.mayOpen(file) {
                button("arrow.up.forward", t("Open with default app", "Mit Standard-App öffnen")) { FileAction.open(file) }
            }
            button("folder", t("Show in Finder", "Im Finder zeigen")) { FileAction.reveal(file) }
            if let openOnBoard {
                button("rectangle.righthalf.inset.filled", t("Open on the whiteboard", "Auf dem Whiteboard öffnen")) { openOnBoard(file) }
            }
        }
    }

    private func button(_ symbol: String, _ help: String, _ action: @escaping () -> Void) -> some View {
        RailButton(symbol: symbol, action: action).help(help).accessibilityLabel(help)
    }
}

private struct RailButton: View {
    let symbol: String
    let action: () -> Void
    @State private var hovered = false
    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(hovered ? Desk.text : Desk.dim)
                .frame(width: 28, height: 28)
                .background(hovered ? Desk.pillSelected : Desk.card, in: Circle())
                .overlay { Circle().strokeBorder(Desk.edge) }
                .contentShape(Circle())
        }
        .buttonStyle(.press)
        .onHover { hovered = $0 }
    }
}

/// What the buttons and the menu do with a file. Every action checks again that the file is still the one shown;
/// "Open" is offered only for passive documents (FileMentions.mayOpen), never for apps, scripts, links or web pages.
enum FileAction {
    @MainActor static func reveal(_ file: URL) {
        guard PreviewCache.shared.verify(file) else { return }
        NSWorkspace.shared.activateFileViewerSelecting([file])
    }
    @MainActor static func open(_ file: URL) {
        guard PreviewCache.shared.verify(file), FileMentions.mayOpen(file) else { return }
        NSWorkspace.shared.open(file)
    }
}

/// The actions every preview offers. Files that would run something when opened (apps, scripts, installers, web
/// pages) are not offered "Open": an agent wrote them, and a click must not start them.
struct FileActions: View {
    let file: URL
    let quickLook: () -> Void
    var body: some View {
        Button(t("Quick Look", "Übersicht"), action: quickLook)
        Button(t("Show in Finder", "Im Finder zeigen")) { FileAction.reveal(file) }
        if FileMentions.mayOpen(file) {
            Button(t("Open with Default App", "Mit Standard-App öffnen")) { FileAction.open(file) }
        }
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
                Image(nsImage: image).resizable().aspectRatio(contentMode: .fit).frame(maxWidth: size.width, maxHeight: size.height)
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
        // The wanted size, but never wider than the column offers: the height follows the aspect ratio.
        let size = previewFrame(natural ?? poster?.size ?? CGSize(width: 16, height: 9))
        ZStack {
            if let player {
                PlayerView(player: player)
            } else {
                Button {
                    guard PreviewCache.shared.verify(file) else { return }
                    let fresh = AVPlayer(url: file)
                    player = fresh
                    fresh.play()
                } label: {
                    ZStack {
                        if let poster { Image(nsImage: poster).resizable().aspectRatio(contentMode: .fill) } else { Color.black }
                        Image(systemName: "play.fill").font(.system(size: 22)).foregroundStyle(.white)
                            .frame(width: 54, height: 54).background(.black.opacity(0.55), in: Circle())
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(Rectangle())
                }
                .buttonStyle(.press).help(t("Play", "Abspielen")).accessibilityLabel(t("Play video", "Video abspielen"))
            }
        }
        .aspectRatio(size.width / max(size.height, 1), contentMode: .fit)
        .frame(maxWidth: size.width)
        .clipShape(previewShape)
        .overlay { previewShape.strokeBorder(Color.white.opacity(0.12)) }
        .task(id: file) {
            guard PreviewCache.shared.verify(file) else { return }
            async let image = PreviewCache.shared.thumbnail(file, size: CGSize(width: 880, height: 800))
            natural = await PreviewGate.shared.run { await Self.dimensions(file) }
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
        .frame(maxWidth: 360).frame(height: 44)
        .background(Desk.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .onAppear { if player == nil, PreviewCache.shared.verify(file) { player = AVPlayer(url: file) } }
        .onDisappear { player?.pause() }
    }
}

/// CSV, TSV and XLSX: the first rows and columns as a table that scrolls sideways.
private struct TableFilePreview: View {
    let file: URL
    let quickLook: () -> Void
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
                // Unreadable workbook: the system's thumbnail of the file instead; a click shows it large, like any picture.
                ThumbnailPreview(file: file, open: quickLook)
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

/// Markdown, text and code: the first lines, monospaced. The reading task hangs on a view that is always there,
/// so it also starts while nothing is shown yet; an empty or unreadable file says so.
private struct TextFilePreview: View {
    let file: URL
    @State private var head: String?
    @State private var loaded = false

    var body: some View {
        ZStack(alignment: .leading) {
            if let head, !head.isEmpty {
                Text(head).font(.system(size: 12, design: .monospaced)).foregroundStyle(Desk.dim).lineSpacing(2)
                    .frame(maxWidth: 560, alignment: .leading).padding(12)
                    .background(Desk.incoming, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .textSelection(.enabled)
            } else if loaded {
                Text(head == nil ? t("The text cannot be read.", "Der Text lässt sich nicht lesen.") : t("The file is empty.", "Die Datei ist leer."))
                    .font(.system(size: 12)).foregroundStyle(Desk.faint).padding(.horizontal, 4)
            } else {
                Color.clear.frame(width: 1, height: 1)
            }
        }
        .task(id: file) {
            head = await PreviewCache.shared.text(file)
            loaded = true
        }
    }
}

/// The first lines of a text file: at most 8 KB read, 12 lines of 200 characters. Read from a regular file only,
/// checked on the opened file itself.
enum TextHead {
    static let lines = 12
    static let bytes = 8192

    static func firstLines(of file: URL, count: Int = lines) -> String? {
        guard let (handle, _) = AppPaths.openRegular(file.path) else { return nil }
        defer { try? handle.close() }
        guard let data = try? handle.read(upToCount: bytes) ?? Data() else { return nil }
        let text = String(decoding: data, as: UTF8.self)
        let all = text.components(separatedBy: "\n")
        var shown = all.prefix(count).map { String($0.prefix(200)) }
        if all.count > count || data.count == bytes { shown.append("…") }
        return shown.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
