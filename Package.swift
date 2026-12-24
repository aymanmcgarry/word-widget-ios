// swift-tools-version: 5.9
// Only for `swift test` on Linux: the words, the schedule and the save file, checked without waiting for a Mac.
// The app itself is made from project.yml.
import PackageDescription

let package = Package(
    name: "Aptword",
    defaultLocalization: "en",
    targets: [
        .target(name: "Aptword", path: ".",
                sources: ["Sources/Core", "Sources/Shared/AppInfo.swift", "Sources/Shared/DiaryStore.swift", "Sources/Shared/WordTime.swift"],
                resources: [.copy("Resources/words.json")]),
        .testTarget(name: "AptwordTests", dependencies: ["Aptword"], path: "Tests", sources: ["DiaryTests.swift", "LastingTests.swift"]),
    ]
)
