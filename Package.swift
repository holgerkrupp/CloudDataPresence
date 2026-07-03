// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "CloudDataPresence",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
        .tvOS(.v17),
        .watchOS(.v10)
    ],
    products: [
        .library(
            name: "CloudDataPresence",
            targets: ["CloudDataPresence"]
        )
    ],
    targets: [
        .target(name: "CloudDataPresence"),
        .testTarget(
            name: "CloudDataPresenceTests",
            dependencies: ["CloudDataPresence"]
        )
    ]
)
