// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "DayFocus",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "DayFocus", targets: ["DayFocus"]),
        .library(name: "DayFocusCore", targets: ["DayFocusCore"])
    ],
    targets: [
        .target(
            name: "DayFocusCore",
            path: "Sources/DayFocusCore"
        ),
        .executableTarget(
            name: "DayFocus",
            dependencies: ["DayFocusCore"],
            path: "Sources/DayFocus"
        ),
        .testTarget(
            name: "DayFocusCoreTests",
            dependencies: ["DayFocusCore"],
            path: "Tests/DayFocusCoreTests"
        )
    ]
)
