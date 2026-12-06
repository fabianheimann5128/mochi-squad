// swift-tools-version: 5.9
import PackageDescription

/// Desk taps: the signal processing and the zone classifier that tell from the built-in microphone where on the desk
/// beside the MacBook the user tapped. A pinned, unchanged copy of HoloCore from Holo (MIT), see README.md.
let package = Package(
    name: "DeskTap",
    platforms: [.macOS(.v14)],
    products: [.library(name: "DeskTapCore", targets: ["DeskTapCore"])],
    targets: [.target(name: "DeskTapCore")]
)
