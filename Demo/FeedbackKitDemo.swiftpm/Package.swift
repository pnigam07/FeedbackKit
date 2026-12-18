// swift-tools-version: 5.9

// A Swift Playgrounds app package: open this folder in Xcode (or Swift Playgrounds)
// and run it on an iPhone simulator.

import PackageDescription
import AppleProductTypes

let package = Package(
    name: "FeedbackKitDemo",
    platforms: [.iOS("17.0")],
    products: [
        .iOSApplication(
            name: "FeedbackKit Demo",
            targets: ["AppModule"],
            bundleIdentifier: "com.example.FeedbackKitDemo",
            displayVersion: "1.0",
            bundleVersion: "1",
            appIcon: .placeholder(icon: .star),
            accentColor: .presetColor(.indigo),
            supportedDeviceFamilies: [.pad, .phone],
            supportedInterfaceOrientations: [
                .portrait, .landscapeRight, .landscapeLeft, .portraitUpsideDown(.when(deviceFamilies: [.pad]))
            ]
        )
    ],
    dependencies: [
        .package(path: "../..")
    ],
    targets: [
        .executableTarget(
            name: "AppModule",
            dependencies: [.product(name: "FeedbackKit", package: "FeedbackKit")],
            path: "."
        )
    ]
)
