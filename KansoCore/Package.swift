// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "KansoCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "KansoCore", targets: ["KansoCore"])
    ],
    targets: [
        .target(name: "KansoCore"),
        .testTarget(name: "KansoCoreTests", dependencies: ["KansoCore"]),
    ]
)
