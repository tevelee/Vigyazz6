// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Vigyazz6",
    targets: [
        .executableTarget(name: "Vigyazz6"),
        .testTarget(name: "Vigyazz6Tests", dependencies: ["Vigyazz6"]),
    ]
)
