// swift-tools-version:5.9
import PackageDescription

var targets: [Target] = [
    .target(name: "DeckCore"),
    .testTarget(name: "DeckCoreTests", dependencies: ["DeckCore"]),
]
var products: [Product] = [.library(name: "DeckCore", targets: ["DeckCore"])]

#if os(macOS)
targets.append(.executableTarget(name: "ReelDeck", dependencies: ["DeckCore"]))
products.append(.executable(name: "ReelDeck", targets: ["ReelDeck"]))
#endif

let package = Package(
    name: "ReelDeck",
    platforms: [.macOS(.v14)],
    products: products,
    targets: targets
)
