// swift-tools-version: 5.9
import PackageDescription
let package = Package(name: "GymCore", products: [.library(name: "GymCore", targets: ["GymCore"])], targets: [.target(name: "GymCore", path: "Sources/Core"), .testTarget(name: "GymCoreTests", dependencies: ["GymCore"], path: "Tests", resources: [.copy("Fixtures")])])
