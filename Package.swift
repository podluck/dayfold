// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "Dayfold",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "DayfoldCore"),
        .executableTarget(name: "Dayfold", dependencies: ["DayfoldCore"]),
        .executableTarget(name: "DayfoldChecks", dependencies: ["DayfoldCore"], path: "Tests/DayfoldCoreTests")
    ]
)
