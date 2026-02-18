// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "YoutubePlaylistDownloader",
    platforms: [
        .macOS(.v14),
    ],
    products: [
        .executable(
            name: "YoutubePlaylistDownloaderApp",
            targets: ["YoutubePlaylistDownloaderApp"]
        ),
        .library(name: "AppCore", targets: ["AppCore"]),
        .library(name: "PlaylistDomain", targets: ["PlaylistDomain"]),
        .library(name: "ProcessRunner", targets: ["ProcessRunner"]),
        .library(name: "YTDLPKit", targets: ["YTDLPKit"]),
        .library(name: "DownloadFeature", targets: ["DownloadFeature"]),
    ],
    targets: [
        .target(name: "AppCore"),
        .target(name: "PlaylistDomain"),
        .target(name: "ProcessRunner", dependencies: ["AppCore"]),
        .target(name: "YTDLPKit", dependencies: ["AppCore", "PlaylistDomain", "ProcessRunner"]),
        .target(name: "DownloadFeature", dependencies: ["AppCore", "PlaylistDomain", "YTDLPKit"]),
        .executableTarget(name: "YoutubePlaylistDownloaderApp", dependencies: ["AppCore", "DownloadFeature"]),
        .testTarget(name: "PlaylistDomainTests", dependencies: ["PlaylistDomain"]),
        .testTarget(name: "ProcessRunnerTests", dependencies: ["ProcessRunner"]),
        .testTarget(name: "YTDLPKitTests", dependencies: ["YTDLPKit", "PlaylistDomain"]),
        .testTarget(name: "DownloadFeatureTests", dependencies: ["DownloadFeature", "PlaylistDomain"]),
    ]
)
