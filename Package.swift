// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "FeedbackKit",
    defaultLocalization: "en",
    platforms: [
        .iOS(.v17),
        // macOS is listed so the rules engine and its tests run with `swift test`.
        .macOS(.v14)
    ],
    products: [
        .library(name: "FeedbackKit", targets: ["FeedbackKit"])
    ],
    targets: [
        .target(
            name: "FeedbackKit",
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "FeedbackKitTests",
            dependencies: ["FeedbackKit"]
        )
    ]
)
