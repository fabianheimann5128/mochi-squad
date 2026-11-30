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
    let preview: UIImage?
    static func == (a: Outgoing, b: Outgoing) -> Bool { a.id == b.id }
}

/// Photos, scans and files the user sends with a message, and files the Mac sends back on request. Everything
/// travels in sealed pieces over the existing link (FilePart); nothing goes anywhere else.
@MainActor final class PhoneFiles: ObservableObject {
    /// What waits in the composer.
    @Published var draft = [Outgoing]()
    /// Files from the Mac, by answer and name.
    @Published private(set) var received = [String: URL]()
    /// Files being fetched: their progress 0…1.
    @Published private(set) var fetching = [String: Double]()
    @Published var problem: String?

    /// At most this many attachments per message.
    static let maxDraft = 6
    /// Photos are made smaller before they travel: the long side at most this many pixels.
    static let photoSide: CGFloat = 2560

    /// The pieces of each sent message's files, kept while the message may still have to go again.
    private var pieces = [UUID: [FilePart]]()
    private let assembler: FileAssembler
    private let folder: URL

    init(folder: URL? = nil) {
        let base = folder ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("From the Mac", isDirectory: true)
        self.folder = base
        assembler = FileAssembler(folder: base)
    }

    static func key(_ line: UUID, _ name: String) -> String { line.uuidString + "|" + name }

    // MARK: Adding to the composer

    var canAdd: Bool { draft.count < Self.maxDraft }

    func add(photo image: UIImage, name: String? = nil) {
        guard canAdd, let data = Self.jpeg(image) else { problem = Self.unreadable; return }
        let stamp = Date().formatted(.dateTime.year().month(.twoDigits).day(.twoDigits).hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
            .replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: ":", with: "-").replacingOccurrences(of: ", ", with: " ")
        append(Outgoing(name: name ?? t("Photo \(stamp).jpg", "Foto \(stamp).jpg"), kind: .photo, data: data, preview: image))
    }

    func add(scan: VNDocumentCameraScan) {
        guard canAdd, let data = Self.pdf(scan) else { problem = Self.unreadable; return }
        let stamp = Date().formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)).replacingOccurrences(of: ":", with: "-")
        append(Outgoing(name: t("Scan \(stamp).pdf", "Scan \(stamp).pdf"), kind: .scan, data: data, preview: scan.pageCount > 0 ? scan.imageOfPage(at: 0) : nil))
    }

    func add(file url: URL) {
        guard canAdd else { return }
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url), !data.isEmpty else { problem = Self.unreadable; return }
        append(Outgoing(name: url.lastPathComponent, kind: .document, data: data, preview: nil))
    }

    func add(picked items: [PhotosPickerItem]) async {
        for item in items.prefix(Self.maxDraft - draft.count) {
            guard let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) else {
                problem = Self.unreadable
                continue
            }
            add(photo: image)
        }
    }

    private func append(_ item: Outgoing) {
        guard item.data.count <= FilePart.maxSize else {
            problem = t("“\(item.name)” is larger than 25 MB and cannot be sent.", "„\(item.name)“ ist größer als 25 MB und lässt sich nicht schicken.")
            return
        }
        problem = nil
        draft.append(item)
    }

    static var unreadable: String { t("That could not be read. Try another one.", "Das ließ sich nicht lesen. Versuch ein anderes.") }

    // MARK: Sending

    /// Cuts the composer's files into pieces for the message `line` and empties the composer. The names go with the line.
    func take(for line: UUID, squad: String?) -> [String] {
        let items = draft
        draft = []
        var names = [String]()
        var all = [FilePart]()
        for item in items {
            guard let parts = FilePart.pieces(of: item.data, name: item.name, kind: item.kind, chat: line, squad: squad) else { continue }
            names.append(parts[0].name)
            all += parts
        }
        if !all.isEmpty { pieces[line] = all }
        return names
    }

    func pieces(for line: UUID) -> [FilePart] { pieces[line] ?? [] }
    /// Once the Mac has the message, its pieces are no longer needed here.
    func delivered(_ line: UUID) { pieces[line] = nil }

    // MARK: Receiving

    /// A piece of a file the Mac sends back. True when a file is complete.
    @discardableResult
    func receive(_ part: FilePart) -> Bool {
        guard part.kind == .result, let line = part.chat else { return false }
        let key = Self.key(line, part.name)
        switch assembler.add(part) {
        case .partial(let got, let count): fetching[key] = Double(got) / Double(count); return false
        case .finished(let done):
            fetching[key] = nil
            received[key] = done.file
            return true
        case .rejected:
            fetching[key] = nil
            return false
        }
    }

    func started(_ line: UUID, _ name: String) { fetching[Self.key(line, name)] = 0 }
    func failed(_ line: UUID, _ name: String) { fetching[Self.key(line, name)] = nil }

    // MARK: Encoding

    static func jpeg(_ image: UIImage) -> Data? {
        let size = image.size
        let scale = min(1, photoSide / max(size.width, size.height, 1))
        let target = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let drawn = UIGraphicsImageRenderer(size: target, format: format).image { _ in image.draw(in: CGRect(origin: .zero, size: target)) }
        return drawn.jpegData(compressionQuality: 0.82)
    }

    static func pdf(_ scan: VNDocumentCameraScan) -> Data? {
        guard scan.pageCount > 0 else { return nil }
        let data = NSMutableData()
        let first = scan.imageOfPage(at: 0)
        UIGraphicsBeginPDFContextToData(data, CGRect(origin: .zero, size: first.size), nil)
        for index in 0..<scan.pageCount {
            let page = scan.imageOfPage(at: index)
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
            if VNDocumentCameraViewController.isSupported {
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
            if case .success(let urls) = result { urls.forEach(files.add(file:)) }
        }
        .fullScreenCover(isPresented: $camera) {
            CameraPicker { image in
                camera = false
                if let image { files.add(photo: image) }
            }.ignoresSafeArea()
        }
        .fullScreenCover(isPresented: $scanner) {
            ScanPicker { scan in
                scanner = false
                if let scan { files.add(scan: scan) }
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
                        HStack(spacing: 8) {
                            ForEach(files.draft) { item in tile(item) }
                        }.padding(.horizontal, 16).padding(.top, 6)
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
            Button { files.draft.removeAll { $0.id == item.id } } label: {
                Image(systemName: "xmark").font(.caption2.weight(.bold)).foregroundStyle(.white)
                    .frame(width: 22, height: 22).background(.black.opacity(0.7), in: Circle())
            }
            .offset(x: 6, y: -6)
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
