import AVFoundation
import MochiLink
import PhotosUI
import QuickLook
import SwiftUI
import UIKit
import VisionKit

/// A photo, scan or file waiting in the composer until the message goes out.
struct Outgoing: Identifiable, Equatable {
    let id = UUID()
    let name: String
    let kind: FilePart.Kind
    let data: Data
    /// A small picture for the composer's tile (never the full photo, which would stay in memory with it).
    let preview: UIImage?
    static func == (a: Outgoing, b: Outgoing) -> Bool { a.id == b.id }
}

/// Photos, scans and files the user sends with a message, and files the Mac sends back on request. Everything
/// travels in sealed pieces over the existing link (FilePart); nothing goes anywhere else. All of it belongs to one
/// pairing: another Mac finds nothing of the previous one here (finding B15).
@MainActor final class PhoneFiles: ObservableObject {
    /// What waits in the composer.
    @Published var draft = [Outgoing]()
    /// Files from the Mac, by answer and name; known again after a restart (finding B61).
    @Published private(set) var received = [String: URL]()
    /// Files being fetched: their progress 0…1.
    @Published private(set) var fetching = [String: Double]()
    @Published var problem: String?

    /// At most this many attachments per message.
    static let maxDraft = 6
    /// Photos are made smaller before they travel: the long side at most this many pixels.
    nonisolated static let photoSide: CGFloat = 2560
    /// A file being fetched that brings no piece for this long is given up, and can be fetched again (finding B52).
    static let fetchPatience: TimeInterval = 45

    /// The files of sent messages until the Mac has them, on disk (finding B06).
    private let pending: PendingFiles
    private let fetched: FetchedFiles
    private let assembler: FileAssembler
    /// The pairing everything here belongs to (`Pairing.identity`); empty without one.
    private(set) var pairing = ""
    /// When the latest piece of each file being fetched came (or the request went out).
    private var lastPiece = [String: Date]()
    private var watchdog: Task<Void, Never>?

    init(folder: URL? = nil) {
        let support = folder?.deletingLastPathComponent() ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let base = folder ?? support.appendingPathComponent("From the Mac", isDirectory: true)
        assembler = FileAssembler(folder: base)
        fetched = FetchedFiles(folder: base)
        pending = PendingFiles(folder: support.appendingPathComponent("To the Mac", isDirectory: true))
    }

    static func key(_ line: UUID, _ name: String) -> String { line.uuidString + "|" + name }

    // MARK: Pairing

    /// The pairing the app shows now. Files of another pairing (or of none) go, with the composer's draft.
    func bind(to pairing: String?) {
        guard let pairing, !pairing.isEmpty else { reset(); return }
        if !self.pairing.isEmpty, self.pairing != pairing { reset() }
        self.pairing = pairing
        received = fetched.all(pairing: pairing)
    }

    /// Everything of the pairing goes: the draft, files fetched and on their way, files waiting to be sent.
    func reset() {
        draft = []; problem = nil; fetching = [:]; received = [:]; lastPiece = [:]
        watchdog?.cancel(); watchdog = nil
        pending.removeAll()
        fetched.removeAll()
        pairing = ""
    }

    // MARK: Adding to the composer

    var canAdd: Bool { draft.count < Self.maxDraft }
    var room: Int { max(0, Self.maxDraft - draft.count) }

    /// A photo: made smaller and encoded off the main thread; the tile gets a small picture of it.
    func add(photo image: UIImage, name: String? = nil) async {
        guard canAdd else { problem = Self.full([name ?? t("Photo", "Foto")]); return }
        let stamp = Date().formatted(.dateTime.year().month(.twoDigits).day(.twoDigits).hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
            .replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: ":", with: "-").replacingOccurrences(of: ", ", with: " ")
        let (data, preview) = await Task.detached(priority: .userInitiated) { (Self.jpeg(image), Self.thumbnail(image)) }.value
        guard let data else { problem = Self.unreadable; return }
        append(Outgoing(name: name ?? t("Photo \(stamp).jpg", "Foto \(stamp).jpg"), kind: .photo, data: data, preview: preview))
    }

    func add(scan: VNDocumentCameraScan) async {
        guard canAdd else { problem = Self.full([t("Scan", "Scan")]); return }
        let pages = (0..<scan.pageCount).map(scan.imageOfPage(at:))
        let stamp = Date().formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)).replacingOccurrences(of: ":", with: "-")
        let (data, preview) = await Task.detached(priority: .userInitiated) { (Self.pdf(pages), pages.first.flatMap(Self.thumbnail)) }.value
        guard let data else { problem = Self.unreadable; return }
        append(Outgoing(name: t("Scan \(stamp).pdf", "Scan \(stamp).pdf"), kind: .scan, data: data, preview: preview))
    }

    /// Files from the file picker: only as many as still fit (the others are named), each checked for its size before
    /// it is read, and read off the main thread (findings B53, B60). Every problem stays until the next action.
    func add(files urls: [URL]) async {
        var problems = [String]()
        let taken = Array(urls.prefix(room)), left = urls.dropFirst(room)
        for url in taken {
            switch await Task.detached(priority: .userInitiated, operation: { Self.read(url) }).value {
            case .data(let data): append(Outgoing(name: url.lastPathComponent, kind: .document, data: data, preview: nil), quiet: true)
            case .tooLarge: problems.append(Self.tooLarge(url.lastPathComponent))
            case .unreadable: problems.append(Self.unreadable)
            }
        }
        if !left.isEmpty { problems.append(Self.full(left.map(\.lastPathComponent))) }
        problem = problems.isEmpty ? nil : problems.joined(separator: " ")
    }

    func add(picked items: [PhotosPickerItem]) async {
        var problems = [String]()
        let taken = Array(items.prefix(room))
        for item in taken {
            guard let data = try? await item.loadTransferable(type: Data.self), data.count <= 200 * 1024 * 1024,
                  let image = UIImage(data: data) else {
                problems.append(Self.unreadable)
                continue
            }
            await add(photo: image)
            if let problem { problems.append(problem) }
        }
        if items.count > taken.count { problems.append(Self.full(Array(repeating: t("Photo", "Foto"), count: items.count - taken.count))) }
        problem = problems.isEmpty ? nil : problems.joined(separator: " ")
    }

    private func append(_ item: Outgoing, quiet: Bool = false) {
        guard canAdd else { problem = Self.full([item.name]); return }
        guard item.data.count <= FilePart.maxSize else { problem = Self.tooLarge(item.name); return }
        if !quiet { problem = nil }
        draft.append(item)
    }

    enum Read { case data(Data), tooLarge, unreadable }

    /// A picked file, read only if it is a regular file of at most `FilePart.maxSize` bytes; never more than that.
    nonisolated static func read(_ url: URL) -> Read {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        let values = try? url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
        if values?.isRegularFile == false { return .unreadable }
        if let size = values?.fileSize, size > FilePart.maxSize { return .tooLarge }
        guard let handle = try? FileHandle(forReadingFrom: url) else { return .unreadable }
        defer { try? handle.close() }
        guard let data = try? handle.read(upToCount: FilePart.maxSize + 1), !data.isEmpty else { return .unreadable }
        return data.count > FilePart.maxSize ? .tooLarge : .data(data)
    }

    static var unreadable: String { t("That could not be read. Try another one.", "Das ließ sich nicht lesen. Versuch ein anderes.") }
    static func tooLarge(_ name: String) -> String {
        t("“\(name)” is larger than 25 MB and cannot be sent.", "„\(name)“ ist größer als 25 MB und lässt sich nicht schicken.")
    }
    static func full(_ names: [String]) -> String {
        let list = names.joined(separator: ", ")
        return t("At most \(maxDraft) attachments per message. Not added: \(list).",
                 "Höchstens \(maxDraft) Anhänge pro Nachricht. Nicht übernommen: \(list).")
    }

    // MARK: Sending

    /// Keeps the composer's files on disk for the message `line` and empties the composer; the names go with the
    /// line. Nil if they could not be kept: then the composer keeps them and nothing is sent.
    func take(for line: UUID, squad: String?) -> [String]? {
        guard !draft.isEmpty else { return [] }
        guard let items = pending.keep(draft.map { ($0.name, $0.kind, $0.data) }, line: line, squad: squad, pairing: pairing) else {
            problem = t("The attachments could not be saved on this iPhone (storage full?). Nothing was sent.",
                        "Die Anhänge ließen sich auf diesem iPhone nicht speichern (Speicher voll?). Nichts wurde gesendet.")
            return nil
        }
        draft = []
        return items.map(\.name)
    }

    /// The composer's files for a demo message: they leave the composer, nothing is kept or sent.
    func takeForDemo() -> [String] {
        let names = draft.map(\.name)
        draft = []
        return names
    }

    /// The pieces of the message's files, read from disk; nil if they are not all there any more.
    func pieces(for line: UUID, squad: String?) -> [FilePart]? { pending.pieces(for: line, pairing: pairing, squad: squad) }
    /// The same files for a message sent again as a new one; nil if they are no longer all there.
    func move(from old: UUID, to new: UUID, squad: String?) -> [String]? {
        pending.move(from: old, to: new, pairing: pairing, squad: squad)?.map(\.name)
    }
    /// Once the Mac has the message (or it was thrown away), its files are no longer needed here.
    func delivered(_ line: UUID) { pending.remove(line) }
    /// Only the files of these messages stay (the others reached the Mac, were thrown away or left the chat).
    func keepOnly(_ lines: Set<UUID>) { pending.retain(lines, pairing: pairing) }

    // MARK: Receiving

    /// A piece of a file the Mac sends back. True when a file is complete.
    @discardableResult
    func receive(_ part: FilePart) -> Bool {
        guard part.kind == .result, let line = part.chat else { return false }
        let key = Self.key(line, part.name)
        switch assembler.add(part) {
        case .partial(let got, let count):
            fetching[key] = Double(got) / Double(count)
            lastPiece[key] = Date()
            return false
        case .finished(let done):
            fetching[key] = nil; lastPiece[key] = nil
            received[key] = done.file
            if !pairing.isEmpty { fetched.note(done.file, for: key, pairing: pairing) }
            return true
        case .rejected:
            fetching[key] = nil; lastPiece[key] = nil
            return false
        }
    }

    func started(_ line: UUID, _ name: String) {
        let key = Self.key(line, name)
        fetching[key] = 0
        lastPiece[key] = Date()
        watch()
    }

    func failed(_ line: UUID, _ name: String) {
        let key = Self.key(line, name)
        fetching[key] = nil; lastPiece[key] = nil
    }

    /// Gives up on files that stopped coming (the connection broke before the last piece): "Get it" is offered again.
    private func watch() {
        guard watchdog == nil else { return }
        watchdog = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(5))
                guard let self else { return }
                self.giveUp(now: Date())
                if self.fetching.isEmpty { self.watchdog = nil; return }
            }
        }
    }

    func giveUp(now: Date) {
        let stale = lastPiece.filter { now.timeIntervalSince($0.value) > Self.fetchPatience }.map(\.key)
        guard !stale.isEmpty else { return }
        for key in stale { fetching[key] = nil; lastPiece[key] = nil }
        problem = t("A file did not arrive completely. Tap “Get it” to try again.", "Eine Datei kam nicht vollständig an. Tippe auf „Holen“, um es nochmal zu versuchen.")
    }

    // MARK: Encoding

    nonisolated static func jpeg(_ image: UIImage) -> Data? {
        let size = image.size
        let scale = min(1, photoSide / max(size.width, size.height, 1))
        let target = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let drawn = UIGraphicsImageRenderer(size: target, format: format).image { _ in image.draw(in: CGRect(origin: .zero, size: target)) }
        return drawn.jpegData(compressionQuality: 0.82)
    }

    /// A picture for the 64 pt tile (at 3×).
    nonisolated static func thumbnail(_ image: UIImage) -> UIImage? {
        let size = image.size
        guard size.width > 0, size.height > 0 else { return nil }
        let scale = 192 / min(size.width, size.height)
        let target = CGSize(width: (size.width * min(1, scale)).rounded(), height: (size.height * min(1, scale)).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: target, format: format).image { _ in image.draw(in: CGRect(origin: .zero, size: target)) }
    }

    nonisolated static func pdf(_ pages: [UIImage]) -> Data? {
        guard let first = pages.first else { return nil }
        let data = NSMutableData()
        UIGraphicsBeginPDFContextToData(data, CGRect(origin: .zero, size: first.size), nil)
        for page in pages {
            UIGraphicsBeginPDFPageWithInfo(CGRect(origin: .zero, size: page.size), nil)
            page.draw(in: CGRect(origin: .zero, size: page.size))
        }
        UIGraphicsEndPDFContext()
        return data as Data
    }
}

// MARK: - Camera and scanner

/// Whether the camera may be used, asked only at the moment it is needed.
enum CameraAccess {
    static func check() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: return true
        case .notDetermined: return await AVCaptureDevice.requestAccess(for: .video)
        default: return false
        }
    }
}

/// The system camera for one photo.
struct CameraPicker: UIViewControllerRepresentable {
    let done: (UIImage?) -> Void
    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let done: (UIImage?) -> Void
        init(done: @escaping (UIImage?) -> Void) { self.done = done }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            done(info[.originalImage] as? UIImage)
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { done(nil) }
    }
    func makeCoordinator() -> Coordinator { Coordinator(done: done) }
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}
}

/// The system document scanner: pages become one PDF.
struct ScanPicker: UIViewControllerRepresentable {
    let done: (VNDocumentCameraScan?) -> Void
    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        let done: (VNDocumentCameraScan?) -> Void
        init(done: @escaping (VNDocumentCameraScan?) -> Void) { self.done = done }
        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) { done(scan) }
        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) { done(nil) }
        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) { done(nil) }
    }
    func makeCoordinator() -> Coordinator { Coordinator(done: done) }
    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let scanner = VNDocumentCameraViewController()
        scanner.delegate = context.coordinator
        return scanner
    }
    func updateUIViewController(_ controller: VNDocumentCameraViewController, context: Context) {}
}

// MARK: - Composer pieces

/// The "+" beside the text field: photo, library, scan or file. The camera is asked for only when it is chosen.
struct AttachMenu: View {
    @ObservedObject var files: PhoneFiles
    @State private var camera = false
    @State private var scanner = false
    @State private var library = false
    @State private var importer = false
    @State private var picked = [PhotosPickerItem]()
    @State private var noCamera = false

    var body: some View {
        Menu {
            Button { open(scan: false) } label: { Label(t("Take a photo", "Foto aufnehmen"), systemImage: "camera") }
            Button { library = true } label: { Label(t("Choose photos", "Fotos auswählen"), systemImage: "photo.on.rectangle") }
            if Self.scanAvailable {
                Button { open(scan: true) } label: { Label(t("Scan a document", "Dokument scannen"), systemImage: "doc.viewfinder") }
            }
            Button { importer = true } label: { Label(t("Choose a file", "Datei auswählen"), systemImage: "folder") }
        } label: {
            Image(systemName: "plus").font(.body.weight(.semibold)).foregroundStyle(Desk.text)
                .frame(width: 44, height: 44).background(Desk.field, in: Circle())
                .overlay { Circle().strokeBorder(Desk.edge) }
        }
        .disabled(!files.canAdd)
        .accessibilityLabel(t("Add a photo or file", "Foto oder Datei hinzufügen"))
        .accessibilityIdentifier("attach")
        .photosPicker(isPresented: $library, selection: $picked, maxSelectionCount: PhoneFiles.maxDraft - files.draft.count, matching: .images)
        .onChange(of: picked) { _, items in
            guard !items.isEmpty else { return }
            Task { await files.add(picked: items); picked = [] }
        }
        .fileImporter(isPresented: $importer, allowedContentTypes: [.item], allowsMultipleSelection: true) { result in
            if case .success(let urls) = result { Task { await files.add(files: urls) } }
        }
        .fullScreenCover(isPresented: $camera) {
            CameraPicker { image in
                camera = false
                if let image { Task { await files.add(photo: image) } }
            }.ignoresSafeArea()
        }
        .fullScreenCover(isPresented: $scanner) {
            ScanPicker { scan in
                scanner = false
                if let scan { Task { await files.add(scan: scan) } }
            }.ignoresSafeArea()
        }
        .alert(t("Mochi may not use the camera", "Mochi darf die Kamera nicht nutzen"), isPresented: $noCamera) {
            Button(t("Open Settings", "Einstellungen öffnen")) {
                if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
            }
            Button(t("Not now", "Nicht jetzt"), role: .cancel) {}
        } message: {
            Text(t("To take photos and scan documents for your coordinator, allow the camera for Mochi in Settings.",
                   "Damit du Fotos und Scans an deinen Koordinator schicken kannst, erlaube Mochi in den Einstellungen die Kamera."))
        }
    }

    /// Whether this iPhone can scan documents. UI tests set it (`-MochiScanner yes|no`, debug builds only), since a
    /// simulator never can.
    static var scanAvailable: Bool {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if let index = arguments.firstIndex(of: "-MochiScanner"), index + 1 < arguments.count { return arguments[index + 1] == "yes" }
        #endif
        return VNDocumentCameraViewController.isSupported
    }

    private func open(scan: Bool) {
        Task {
            guard await CameraAccess.check() else { noCamera = true; return }
            if scan { scanner = true } else { camera = true }
        }
    }
}

/// What waits in the composer, as small tiles with an "x".
struct DraftStrip: View {
    @ObservedObject var files: PhoneFiles
    var body: some View {
        if !files.draft.isEmpty || files.problem != nil {
            VStack(alignment: .leading, spacing: 6) {
                if !files.draft.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        // Room around the tiles for the full 44 pt target of each "x".
                        HStack(spacing: 20) {
                            ForEach(files.draft) { item in tile(item) }
                        }.padding(.leading, 16).padding(.trailing, 28).padding(.top, 18)
                    }
                }
                if let problem = files.problem {
                    Text(problem).font(.footnote).foregroundStyle(Desk.warning).padding(.horizontal, 16)
                }
            }
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    private func tile(_ item: Outgoing) -> some View {
        ZStack(alignment: .topTrailing) {
            Group {
                if let preview = item.preview {
                    Image(uiImage: preview).resizable().scaledToFill()
                } else {
                    VStack(spacing: 4) {
                        Image(systemName: "doc.fill").font(.title3).foregroundStyle(Desk.accent)
                        Text(item.name).font(.caption2).foregroundStyle(Desk.dim).lineLimit(2).multilineTextAlignment(.center)
                    }.padding(6)
                }
            }
            .frame(width: 64, height: 64).background(Desk.card).clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            // The "x" stays small to the eye; its target is a full 44 × 44 pt around it (finding B83).
            Button { files.draft.removeAll { $0.id == item.id } } label: {
                Image(systemName: "xmark").font(.caption2.weight(.bold)).foregroundStyle(.white)
                    .frame(width: 22, height: 22).background(.black.opacity(0.7), in: Circle())
                    .frame(width: 44, height: 44).contentShape(Rectangle())
            }
            .offset(x: 17, y: -17)
            .accessibilityLabel(t("Remove \(item.name)", "\(item.name) entfernen"))
        }
        .accessibilityElement(children: .contain)
    }
}

// MARK: - A file an answer named

/// A file on the Mac that an answer named: fetch it to the phone with one tap, then open or share it.
struct MacFileCard: View {
    let line: ChatLine
    let name: String
    @EnvironmentObject private var store: PhoneStore
    @ObservedObject private var files = PhoneStore.shared.files
    @State private var looking: URL?

    var body: some View {
        let key = PhoneFiles.key(line.id, name)
        let file = files.received[key]
        let progress = files.fetching[key]
        HStack(spacing: 10) {
            Image(systemName: file == nil ? "doc" : "doc.fill").foregroundStyle(file == nil ? Desk.dim : Desk.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.footnote.weight(.medium)).foregroundStyle(Desk.text).lineLimit(1).truncationMode(.middle)
                if let progress {
                    ProgressView(value: progress).tint(Desk.accent).frame(maxWidth: 160)
                } else {
                    Text(file == nil ? t("On your Mac", "Auf deinem Mac") : t("On this iPhone", "Auf diesem iPhone"))
                        .font(.caption2).foregroundStyle(Desk.dim)
                }
            }
            Spacer(minLength: 6)
            if let file {
                Button(t("Open", "Öffnen")) { looking = file }.font(.footnote.weight(.semibold))
                ShareLink(item: file) { Image(systemName: "square.and.arrow.up") }.font(.footnote)
                    .accessibilityLabel(t("Share", "Teilen"))
            } else if progress == nil, !store.demo {
                Button { store.fetch(name, of: line) } label: {
                    Label(t("Get it", "Holen"), systemImage: "arrow.down.circle").font(.footnote.weight(.semibold))
                }
                .accessibilityIdentifier("fetch-file")
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 9)
        .background(Desk.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .quickLookPreview($looking)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("mac-file")
    }
}

// MARK: - Progress of a task

/// Under the latest own message until the answer comes: how far the Mac is with it.
struct TaskProgress: View {
    enum Step: Int, Equatable { case sent, arrived, working, needsYou }
    let step: Step
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        HStack(spacing: 6) {
            dot(t("Sent", "Gesendet"), reached: true, current: step == .sent)
            bar(step.rawValue >= Step.arrived.rawValue)
            dot(t("Arrived", "Angekommen"), reached: step.rawValue >= Step.arrived.rawValue, current: step == .arrived)
            bar(step.rawValue >= Step.working.rawValue)
            if step == .needsYou {
                dot(t("Needs you", "Braucht dich"), reached: true, current: true, tint: Desk.warning)
            } else {
                dot(t("Working", "Arbeitet"), reached: step == .working, current: step == .working)
            }
        }
        .font(.caption2).frame(maxWidth: .infinity, alignment: .trailing).padding(.trailing, 4)
        .animation(still ? nil : .spring(response: 0.4, dampingFraction: 0.8), value: step)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityIdentifier("task-progress")
    }

    private var label: String {
        switch step {
        case .sent: return t("Sent", "Gesendet")
        case .arrived: return t("Arrived on your Mac", "Auf deinem Mac angekommen")
        case .working: return t("Your coordinator is working on it", "Dein Koordinator arbeitet daran")
        case .needsYou: return t("Needs your answer", "Braucht deine Antwort")
        }
    }

    private func dot(_ text: String, reached: Bool, current: Bool, tint: Color = Desk.accent) -> some View {
        HStack(spacing: 4) {
            Circle().fill(reached ? tint : Desk.edge).frame(width: 7, height: 7)
                .scaleEffect(current && !still ? 1.25 : 1)
            Text(text).foregroundStyle(current ? Desk.text : Desk.dim)
        }
    }

    private func bar(_ filled: Bool) -> some View {
        Capsule().fill(filled ? Desk.accent.opacity(0.7) : Desk.edge).frame(width: 14, height: 2)
    }
}

// MARK: - Start ideas

/// Six things that work from anywhere: tapped, their start lands in the field to be finished.
enum StartIdeas {
    struct Idea { let symbol: String; let title: String; let text: String }
    static var all: [Idea] { [
        Idea(symbol: "chart.bar.xaxis", title: t("Status of my squad", "Stand in meinem Squad"),
             text: t("What is the status in my squad?", "Wie ist der Stand in meinem Squad?")),
        Idea(symbol: "doc.on.doc", title: t("Send me a file", "Schick mir eine Datei"),
             text: t("Put the newest PDF from Downloads into the squad folder and send it to me", "Leg die neueste PDF aus Downloads in den Squad-Ordner und schick sie mir")),
        Idea(symbol: "bell.badge", title: t("Tell me when …", "Sag mir, wenn …"),
             text: t("Tell me when ", "Sag mir Bescheid, wenn ")),
        Idea(symbol: "magnifyingglass", title: t("Research something", "Etwas recherchieren"),
             text: t("Research for me: ", "Recherchiere für mich: ")),
        Idea(symbol: "square.and.pencil", title: t("Draft a text", "Einen Text entwerfen"),
             text: t("Write me a draft for ", "Schreib mir einen Entwurf für ")),
        Idea(symbol: "camera", title: t("Explain a photo", "Ein Foto erklären"),
             text: t("What do you see in this photo? ", "Was siehst du auf diesem Foto? ")),
    ] }
}
