// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "BeadLinks",
    platforms: [.iOS("27.2"), .macOS(.v15)],
    products: [.library(name: "BeadLinks", targets: ["BeadLinks"])],
    targets: [.target(name: "BeadLinks")]
)
