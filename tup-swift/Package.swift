// swift-tools-version: 5.7
import PackageDescription

let package = Package(
    name: "TarsKit",
    products: [.library(name: "TarsKit", targets: ["TarsKit"])],
    targets: [
        .target(name: "TarsKit"),
        .testTarget(name: "TarsKitTests", dependencies: ["TarsKit"])
    ]
)
