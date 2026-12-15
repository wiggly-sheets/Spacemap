// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "spacemap",
    defaultLocalization: "en",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "Spacemap", targets: ["spacemap"]),
    ],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.9.5"),
    ],
    targets: [
        .executableTarget(
            name: "spacemap",
            dependencies: [
                .product(name: "Sparkle", package: "Sparkle"),
            ],
            path: "Sources/spacemap",
            exclude: ["Info.plist", "ARCHITECTURE.md"],
            resources: [
                .process("AppIcon.icns"),
                .process("spacemap.icns"),
                .process("Resources"),
            ],
            linkerSettings: [
                .linkedFramework("CoreGraphics"),
                .linkedFramework("CoreText"),
                .linkedFramework("ApplicationServices"),
                .linkedFramework("AppKit"),
                .linkedLibrary("c++")
            ]
        ),
        .testTarget(
            name: "spacemapTests",
            dependencies: ["spacemap"],
            path: "Tests/spacemapTests",
            exclude: ["Fixtures/config-golden.toml"]
        )
    ]
)
