// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "BeadLinks",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [.library(name: "BeadLinks", targets: ["BeadLinks"])],
    targets: [.target(name: "BeadLinks")]
)
