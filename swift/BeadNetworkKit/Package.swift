// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "BeadNetworkKit",
    platforms: [.iOS("27.2"), .macOS("26.0")],
    products: [
        .library(name: "BeadNetworkKit", targets: ["BeadNetworkKit"]),
        .executable(name: "ReadScene", targets: ["ReadScene"]),
    ],
    targets: [
        .target(name: "BeadNetworkKit", exclude: [
            "check-swift-panic-site.sh",
            "Clock/check-swift-no-time-wait.sh",
            "Node/check-swift-no-locks.sh",
            "Ring/check-swift-no-entity-per-instance.sh",
        ]),
        .executableTarget(name: "ReadScene", dependencies: ["BeadNetworkKit"]),
    ]
)
