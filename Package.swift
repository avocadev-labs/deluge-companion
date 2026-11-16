// swift-tools-version:5.9
// Lets the folder open directly in Xcode (File > Open). ./build.sh compiles with swiftc and
// does not depend on this manifest (SwiftPM is unreliable on Command Line Tools-only Macs).
import PackageDescription

let package = Package(
    name: "DelugeCompanion",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "DelugeCompanion", path: "Sources/DelugeCompanion")
    ]
)
