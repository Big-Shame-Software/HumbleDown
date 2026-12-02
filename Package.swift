// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "HumbleDown",
    platforms: [.macOS(.v27)],
    products: [
        .executable(name: "HumbleDown", targets: ["HumbleDown"]),
        .executable(name: "humble-inventory", targets: ["InventoryCLI"]),
        .library(name: "HumbleCore", targets: ["HumbleCore"])
    ],
    dependencies: [
        // Fixed-version copy of Big Shame Gadgets (Scripts/update-gadgets.sh), for Help ▸ Report an Issue….
        .package(path: "Packages/Gadgets"),
    ],
    targets: [
        .target(name: "HumbleCore"),
        .executableTarget(name: "HumbleDown", dependencies: ["HumbleCore", .product(name: "BSSFeedback", package: "Gadgets")], path: "Sources/HumbleApp"),
        .executableTarget(name: "InventoryCLI", dependencies: ["HumbleCore"]),
        .testTarget(name: "HumbleCoreTests", dependencies: ["HumbleCore"])
    ]
)
