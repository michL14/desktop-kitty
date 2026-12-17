// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PetitChat",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "PetitChat", targets: ["PetitChat"]),
    ],
    targets: [
        .target(name: "ChatCore"),
        .executableTarget(name: "PetitChat", dependencies: ["ChatCore"], resources: [.process("Resources")]),
        .testTarget(name: "ChatCoreTests", dependencies: ["ChatCore"]),
    ]
)
