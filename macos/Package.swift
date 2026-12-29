// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "novrin-clan-keep",
    platforms: [.macOS(.v14)],
    dependencies: [.package(path: "../../novrin-kit")],
    targets: [
        // Fast also in a debug build: the tests fight thousands of battles
        .target(name: "KeepCore", swiftSettings: [.unsafeFlags(["-O"], .when(configuration: .debug))]),
        // Measures battles and prints villages while the numbers are being chosen. Not part of the app
        .executableTarget(name: "KeepLab", dependencies: ["KeepCore"]),
        .executableTarget(name: "NovrinClanKeep", dependencies: [
            "KeepCore", .product(name: "NovrinKit", package: "novrin-kit"), .product(name: "NovrinUI", package: "novrin-kit"),
        ]),
        .testTarget(name: "KeepCoreTests", dependencies: ["KeepCore"]),
        .testTarget(name: "NovrinClanKeepTests", dependencies: ["NovrinClanKeep", "KeepCore"]),
    ],
    swiftLanguageModes: [.v6]
)
