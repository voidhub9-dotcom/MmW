// swift-tools-version:5.9
// Platform-independent core of RocketProxy (HTTP parsing, chunked decoding, redaction, X.509
// encoding, HAR export, traffic log). The iOS app and tunnel extension compile these same files
// directly; this package exists so the core can be unit-tested with `swift test` on macOS or Linux.
import PackageDescription

let package = Package(
    name: "RocketCore",
    platforms: [.iOS(.v17), .macOS(.v13)],
    products: [
        .library(name: "RocketCore", targets: ["RocketCore"])
    ],
    targets: [
        .target(name: "RocketCore", path: "Shared/Core"),
        .testTarget(name: "RocketCoreTests", dependencies: ["RocketCore"], path: "Tests/RocketCoreTests")
    ]
)
