// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "apple-codesign",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Apple Codesign", targets: ["Apple Codesign"]),
        .library(name: "Apple Codesign Release", targets: ["Apple Codesign Release"]),
        .library(name: "Apple Codesign Test Support", targets: ["Apple Codesign Test Support"]),
    ],
    traits: [
        .trait(name: "Release", description: "Apple Codesign Release: the signing contract of release's app release, answered by the signing tools")
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/apple-publications", branch: "main"),
        .package(url: "https://github.com/rule-codes/interface", branch: "main"),
        .package(url: "https://github.com/rule-codes/process", branch: "main", traits: ["Interface"]),
        .package(url: "https://github.com/rule-codes/path", branch: "main"),
        .package(url: "https://github.com/rule-codes/time", branch: "main"),
        .package(url: "https://github.com/rule-codes/iso-8601-1", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-5280", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-7468", branch: "main"),
        .package(url: "https://github.com/rule-codes/iso-8825-1", branch: "main"),
        .package(url: "https://github.com/rule-codes/plist", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/release",
            branch: "main",
            traits: [.trait(name: "App", condition: .when(traits: ["Release"]))]
        ),
        .package(url: "https://github.com/rule-codes/product", branch: "main", traits: ["Macro"]),
    ],
    targets: [
        .target(
            name: "Apple Codesign",
            dependencies: [
                .product(name: "Product Macro", package: "product"),
                .product(name: "Apple", package: "apple-publications"),
                .product(name: "Interface", package: "interface"),
                .product(name: "Process", package: "process"),
                .product(name: "Process Interface", package: "process"),
                .product(name: "Path", package: "path"),
                .product(name: "Time", package: "time"),
                .product(name: "ISO 8601-1", package: "iso-8601-1"),
                .product(name: "IETF RFC 5280", package: "ietf-rfc-5280"),
                .product(name: "IETF RFC 7468", package: "ietf-rfc-7468"),
                .product(name: "ISO 8825-1", package: "iso-8825-1"),
                .product(name: "Plist", package: "plist"),
            ]
        ),
        .target(
            name: "Apple Codesign Release",
            dependencies: [
                .target(name: "Apple Codesign"),
                .product(name: "Release App", package: "release", condition: .when(traits: ["Release"])),
            ]
        ),
        .target(
            name: "Apple Codesign Test Support",
            dependencies: [
                .target(name: "Apple Codesign")
            ]
        ),
        .testTarget(
            name: "Apple Codesign Tests",
            dependencies: [
                .target(name: "Apple Codesign"),
                .target(name: "Apple Codesign Test Support"),
                .product(name: "Path", package: "path"),
                .product(name: "Process", package: "process"),
                .product(name: "Process Interface", package: "process"),
                .product(name: "Time", package: "time"),
            ]
        ),
        .testTarget(
            name: "Apple Codesign Release Tests",
            dependencies: [
                .target(name: "Apple Codesign"),
                .target(name: "Apple Codesign Release"),
                .product(name: "Release App", package: "release", condition: .when(traits: ["Release"])),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
