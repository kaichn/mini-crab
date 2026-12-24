// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "MiniCrab",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "MiniCrabCore"),
        .executableTarget(name: "MiniCrab", dependencies: ["MiniCrabCore"], resources: [.copy("skins")]),
        .target(name: "MiniCrabWidgetUI", dependencies: ["MiniCrabCore"]),
        // An app extension starts in NSExtensionMain, not in main: bundle.sh wraps it into the .appex.
        .executableTarget(name: "MiniCrabWidget", dependencies: ["MiniCrabCore", "MiniCrabWidgetUI"],
                          linkerSettings: [.unsafeFlags(["-Xlinker", "-e", "-Xlinker", "_NSExtensionMain"])]),
        .testTarget(name: "MiniCrabCoreTests", dependencies: ["MiniCrabCore"]),
    ]
)
