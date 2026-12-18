// swift-tools-version: 6.3
import PackageDescription

let package = Package(
  name: "OlvarStage", platforms: [.macOS(.v14)],
  dependencies: [.package(path: "Vendor/SimKit")],
  targets: [
    .executableTarget(
      name: "Stage", dependencies: ["SimKit"], swiftSettings: [.swiftLanguageMode(.v6)])
  ])
