import SwiftUI
#if os(iOS)
import AVFoundation
import UIKit

/// The camera, reading QR codes. Calls `found` once per code it sees; a code that is not Mochi Squad's is passed on
/// too, so the screen can say so.
struct QRScanner: UIViewControllerRepresentable {
    let found: (String) -> Void

    func makeUIViewController(context: Context) -> ScannerController {
        let controller = ScannerController()
        controller.found = found
        return controller
    }

    func updateUIViewController(_ controller: ScannerController, context: Context) {}

    final class ScannerController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
        var found: ((String) -> Void)?
        private let session = AVCaptureSession()
        private var preview: AVCaptureVideoPreviewLayer?
        private var last: String?
        private let denied = UILabel()

        override func viewDidLoad() {
            super.viewDidLoad()
            view.backgroundColor = .black
            denied.text = t("Mochi needs the camera to read the code. Allow it in Settings › Mochi, or paste the code instead.",
                            "Mochi braucht die Kamera, um den Code zu lesen. Erlaube sie unter Einstellungen › Mochi oder füge den Code ein.")
            denied.numberOfLines = 0
            denied.textAlignment = .center
            denied.textColor = .lightGray
            denied.isHidden = true
            denied.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(denied)
            NSLayoutConstraint.activate([denied.centerYAnchor.constraint(equalTo: view.centerYAnchor),
                                         denied.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32),
                                         denied.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32)])
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async { granted ? self.setUp() : (self.denied.isHidden = false) }
            }
        }

        private func setUp() {
            guard let camera = AVCaptureDevice.default(for: .video), let input = try? AVCaptureDeviceInput(device: camera),
                  session.canAddInput(input) else { denied.isHidden = false; return }
            session.addInput(input)
            let output = AVCaptureMetadataOutput()
            guard session.canAddOutput(output) else { return }
            session.addOutput(output)
            output.setMetadataObjectsDelegate(self, queue: .main)
            output.metadataObjectTypes = [.qr]
            let layer = AVCaptureVideoPreviewLayer(session: session)
            layer.videoGravity = .resizeAspectFill
            layer.frame = view.bounds
            view.layer.insertSublayer(layer, at: 0)
            preview = layer
            DispatchQueue.global(qos: .userInitiated).async { self.session.startRunning() }
        }

        override func viewDidLayoutSubviews() {
            super.viewDidLayoutSubviews()
            preview?.frame = view.bounds
        }

        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            DispatchQueue.global(qos: .userInitiated).async { self.session.stopRunning() }
        }

        func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput objects: [AVMetadataObject], from connection: AVCaptureConnection) {
            guard let code = (objects.first as? AVMetadataMachineReadableCodeObject)?.stringValue, code != last else { return }
            last = code
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            found?(code)
        }
    }
}
#else
/// On the Mac (only used to check the code builds) there is no camera scanner.
struct QRScanner: View {
    let found: (String) -> Void
    var body: some View { Color.black }
}
#endif
