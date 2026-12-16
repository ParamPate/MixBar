// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "Volume",
    platforms: [.macOS("14.2")],
    targets: [
        .executableTarget(name: "Volume", path: "Sources/Volume"),
        .testTarget(name: "VolumeTests", dependencies: ["Volume"])
    ]
)
