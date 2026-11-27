// swift-tools-version: 5.9
import PackageDescription

/// What the Mac app and the iPhone app share: pairing, encryption, the messages they exchange and the ways they
/// reach each other (directly in the same network, or through the user's own iCloud).
let package = Package(
    name: "MochiLink",
    platforms: [.macOS(.v14), .iOS(.v17)],
    products: [.library(name: "MochiLink", targets: ["MochiLink"])],
    targets: [
        .target(name: "MochiLink"),
        // Acts as the phone, to test the Mac side without an iPhone.
        .executableTarget(name: "MochiLinkProbe", dependencies: ["MochiLink"]),
        .testTarget(name: "MochiLinkTests", dependencies: ["MochiLink"]),
    ]
)
