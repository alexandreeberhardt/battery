// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Battery",
    platforms: [.macOS(.v14)],
    targets: [.executableTarget(name: "Battery")]
)
