// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "Volume",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "Volume", path: "Sources/Volume")
    ]
)
