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
        // The field's view and the list of rendered pictures, for the app and for KeepArt
        .target(name: "KeepView"),
        // Models the pictures in code and renders them into Sources/NovrinClanKeep/Art. Not part of the app
        .executableTarget(name: "KeepArt", dependencies: ["KeepView"], swiftSettings: [.unsafeFlags(["-Ounchecked"], .when(configuration: .debug))]),
        .executableTarget(name: "NovrinClanKeep", dependencies: [
            "KeepCore", "KeepView", .product(name: "NovrinKit", package: "novrin-kit"), .product(name: "NovrinUI", package: "novrin-kit"),
        ], resources: [.copy("Art")]),
        .testTarget(name: "KeepCoreTests", dependencies: ["KeepCore"]),
        .testTarget(name: "NovrinClanKeepTests", dependencies: ["NovrinClanKeep", "KeepArt", "KeepCore", "KeepView"]),
    ],
    swiftLanguageModes: [.v6]
)
