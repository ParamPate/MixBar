// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "MixBar",
    platforms: [.macOS("14.2")],
    targets: [
        .executableTarget(name: "MixBar", path: "Sources/MixBar"),
        .testTarget(name: "MixBarTests", dependencies: ["MixBar"])
    ]
)
