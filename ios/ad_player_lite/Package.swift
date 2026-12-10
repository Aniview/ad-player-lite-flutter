// swift-tools-version: 5.9
import PackageDescription
import Foundation

// Flutter 3.41+ generates the FlutterFramework package next to the plugin packages.
// Older Flutter versions don't, so the dependency is added only when it exists.
let flutterFrameworkPath = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .appendingPathComponent("../FlutterFramework")
    .standardized
    .path
let hasFlutterFramework = FileManager.default.fileExists(atPath: flutterFrameworkPath)

var packageDependencies: [Package.Dependency] = [
    .package(url: "https://github.com/Aniview/ad-player-lite-ios-spm.git", from: "1.16.0"),
    .package(url: "https://github.com/Aniview/display-ads-ios-spm.git", from: "1.4.0"),
]

var targetDependencies: [Target.Dependency] = [
    .product(name: "AdPlayerLite", package: "ad-player-lite-ios-spm"),
    .product(name: "DisplayAdsSDK", package: "display-ads-ios-spm"),
]

if hasFlutterFramework {
    packageDependencies.insert(.package(name: "FlutterFramework", path: "../FlutterFramework"), at: 0)
    targetDependencies.insert(.product(name: "FlutterFramework", package: "FlutterFramework"), at: 0)
}

let package = Package(
    name: "ad_player_lite",
    platforms: [
        .iOS("15.0")
    ],
    products: [
        .library(name: "ad-player-lite", targets: ["ad_player_lite"])
    ],
    dependencies: packageDependencies,
    targets: [
        .target(
            name: "ad_player_lite",
            dependencies: targetDependencies,
            resources: [
                .process("PrivacyInfo.xcprivacy"),
            ]
        )
    ]
)
