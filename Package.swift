// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "WeatherDock",
    platforms: [.macOS(.v26)],
    products: [.executable(name: "WeatherDock", targets: ["WeatherDock"])],
    targets: [
        .executableTarget(
            name: "WeatherDock",
            path: "WeatherDock",
            exclude: [
                "Assets.xcassets",
                "AppIcon.icon",
                "Preview Content",
                "Fonts",
                "Info.plist",
                "WeatherDock.entitlements",
            ],
            swiftSettings: [.swiftLanguageMode(.v5)]
        )
    ]
)
