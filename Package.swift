// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "MiniCrab",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "MiniCrabCore"),
        .executableTarget(name: "MiniCrab", dependencies: ["MiniCrabCore"], resources: [.copy("skins")]),
        .testTarget(name: "MiniCrabCoreTests", dependencies: ["MiniCrabCore"]),
    ]
)
