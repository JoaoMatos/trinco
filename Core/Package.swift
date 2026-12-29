// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "TrincoCore",
    platforms: [.macOS(.v26)],
    products: [.library(name: "TrincoCore", targets: ["TrincoCore"])],
    targets: [
        .target(name: "TrincoCore"),
        .testTarget(name: "TrincoCoreTests", dependencies: ["TrincoCore"]),
    ]
)
