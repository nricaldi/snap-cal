// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SnapCal",
    platforms: [
        .macOS(.v14),
        .iOS(.v17)
    ],
    products: [
        .library(
            name: "SnapCalCore",
            targets: ["SnapCalCore"]
        )
    ],
    targets: [
        .target(
            name: "SnapCalCore",
            path: "Sources/SnapCalCore"
        ),
        .testTarget(
            name: "SnapCalCoreTests",
            dependencies: ["SnapCalCore"],
            path: "Tests/SnapCalCoreTests"
        )
    ]
)
