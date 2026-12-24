// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "Scuttlebar",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "ScuttlebarCore"),
        .executableTarget(name: "Scuttlebar", dependencies: ["ScuttlebarCore"], resources: [.copy("skins")]),
        .testTarget(name: "ScuttlebarCoreTests", dependencies: ["ScuttlebarCore"]),
    ]
)
