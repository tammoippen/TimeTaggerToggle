// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "TimeTaggerToggle",
    platforms: [.macOS(.v15)],
    targets: [
        .executableTarget(name: "TimeTaggerToggle"),
        .testTarget(name: "TimeTaggerToggleTests", dependencies: ["TimeTaggerToggle"]),
    ]
)
