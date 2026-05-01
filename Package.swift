// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ConAir",
    platforms: [.macOS(.v15)],
    targets: [
        .executableTarget(
            name: "ConAir",
            path: "Sources/ConAir",
            exclude: ["Info.plist", "ConAirWidget.entitlements"]
        ),
    ]
)
