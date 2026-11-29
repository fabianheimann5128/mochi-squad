import AppKit
import SwiftUI

// Makes the Mac app icon from the master motif, the iPhone icon (a full square that iOS rounds itself):
//     tools/make-icon.sh
// The Mac shape is drawn here: the motif inset as a rounded square with a soft shadow, as macOS icons are.
@main struct MakeIcon {
    @MainActor static func main() {
        let master = URL(fileURLWithPath: CommandLine.arguments[1]), out = URL(fileURLWithPath: CommandLine.arguments[2])
        guard let motif = NSImage(contentsOf: master) else { fatalError("Master icon not readable: \(master.path)") }
        let shape = RoundedRectangle(cornerRadius: 185, style: .continuous)
        let icon = ZStack {
            Image(nsImage: motif).resizable().interpolation(.high).frame(width: 824, height: 824).clipShape(shape)
            shape.strokeBorder(Color.white.opacity(0.12), lineWidth: 3)
        }.frame(width: 824, height: 824).shadow(color: .black.opacity(0.35), radius: 22, y: 12).frame(width: 1024, height: 1024)
        let renderer = ImageRenderer(content: icon)
        renderer.scale = 1
        guard let image = renderer.nsImage, let tiff = image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff),
              let png = rep.representation(using: NSBitmapImageRep.FileType.png, properties: [:]) else { fatalError("Icon could not be rendered.") }
        try! png.write(to: out)
    }
}
