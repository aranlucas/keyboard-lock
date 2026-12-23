// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "KeyboardLock",
    platforms: [.macOS(.v14)],
    targets: [
        .target(
            name: "KeyboardLockCore",
            path: "Keyboard Lock",
            exclude: ["Assets.xcassets", "CleaningView.swift", "KeyboardLockApp.swift"]
        ),
        .testTarget(
            name: "KeyboardLockTests",
            dependencies: ["KeyboardLockCore"],
            path: "Tests"
        ),
    ]
)
