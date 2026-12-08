// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "TimeTaggerToggl",
    platforms: [.macOS(.v15)],
    targets: [
        .executableTarget(name: "TimeTaggerToggl"),
        .testTarget(name: "TimeTaggerTogglTests", dependencies: ["TimeTaggerToggl"]),
    ]
)
