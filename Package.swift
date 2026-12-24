// swift-tools-version:5.9
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// NEXUSWAVE-IOS - the rules of the iPhone app (server link, account, operations, languages, themes) in a package with no
// UIKit or SwiftUI, so they are tested without a phone.
import PackageDescription

let package = Package(
    name: "NexuswaveCore",
    platforms: [.iOS(.v16), .macOS(.v13)],
    products: [.library(name: "NexuswaveCore", targets: ["NexuswaveCore"])],
    targets: [
        .target(name: "NexuswaveCore", resources: [.copy("Resources/i18n"), .copy("Resources/alarm_codes.json")]),
        .testTarget(name: "NexuswaveCoreTests", dependencies: ["NexuswaveCore"]),
    ]
)
