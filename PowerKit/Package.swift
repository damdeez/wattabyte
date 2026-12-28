// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "PowerKit",
    platforms: [.macOS("27.0")],
    products: [
        .library(name: "PowerKit", targets: ["PowerKit"])
    ],
    targets: [
        .target(name: "CPowerKit"),
        .target(name: "PowerKit", dependencies: ["CPowerKit"]),
        .testTarget(name: "PowerKitTests", dependencies: ["PowerKit"]),
    ]
)
