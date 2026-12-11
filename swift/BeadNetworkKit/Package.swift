// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "BeadNetworkKit",
    platforms: [.iOS("27.2"), .macOS("26.0")],
    products: [.library(name: "BeadNetworkKit", targets: ["BeadNetworkKit"])],
    targets: [.target(name: "BeadNetworkKit")]
)
