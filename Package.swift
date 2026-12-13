// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "KoboDo",
    defaultLocalization: "it",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "KoboDo", path: "Sources/KoboDo")
    ]
)
