// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "MMImage",
    platforms: [
        .iOS(.v15),
        .macOS(.v13),
        .tvOS(.v15),
        .visionOS(.v1),
    ],
    products: [
        .library(name: "MMImage", targets: ["MMImage"]),
    ],
    targets: [
        .target(
            name: "MMImage",
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),
        .testTarget(
            name: "MMImageTests",
            dependencies: ["MMImage"],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)
