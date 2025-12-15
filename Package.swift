// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "MusicLibraryExporter",
    platforms: [
        .macOS(.v10_15)
    ],
    products: [
        .executable(name: "music-library-exporter", targets: ["MusicLibraryExporter"])
    ],
    targets: [
        .executableTarget(
            name: "MusicLibraryExporter",
            linkerSettings: [
                .linkedFramework("iTunesLibrary")
            ]
        ),
    ]
)
