// swift-tools-version: 5.9
import PackageDescription

var targets: [Target] = [
    .target(name: "ShelfCore"),
    .testTarget(name: "ShelfCoreTests", dependencies: ["ShelfCore"])
]
#if os(macOS)
targets.append(.executableTarget(name: "OpenShelf", dependencies: ["ShelfCore"]))
#endif
let package = Package(name: "OpenShelf", platforms: [.macOS(.v13)],
                      products: [.library(name: "ShelfCore", targets: ["ShelfCore"])],
                      targets: targets)
