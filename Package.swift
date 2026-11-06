// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MangaBar",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "MangaBar", targets: ["MangaBar"]),
        .executable(name: "MangaBarExtension", targets: ["MangaBarExtension"]),
        .library(name: "MangaBarKit", targets: ["MangaBarKit"])
    ],
    targets: [
        .target(
            name: "MangaBarKit",
            path: "Sources/MangaBarKit"
        ),
        .executableTarget(
            name: "MangaBar",
            dependencies: ["MangaBarKit"],
            path: "Sources/MangaBar"
        ),
        .executableTarget(
            name: "MangaBarExtension",
            dependencies: ["MangaBarKit"],
            path: "Sources/MangaBarExtension"
        ),
        .testTarget(
            name: "MangaBarTests",
            dependencies: ["MangaBarKit"],
            path: "Tests/MangaBarTests"
        )
    ]
)
