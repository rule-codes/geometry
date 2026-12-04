// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "geometry",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Geometry", targets: ["Geometry"]),
        .library(name: "Geometry Standard Library Integration", targets: ["Geometry Standard Library Integration"]),
        .library(name: "Geometry Foundation Library Integration", targets: ["Geometry Foundation Library Integration"]),
        .library(name: "Geometry Test Support", targets: ["Geometry Test Support"]),
        .library(name: "Geometry Boundary", targets: ["Geometry Boundary"]),
    ],
    traits: [
        .trait(name: "Boundary", description: "Boundary integration", enabledTraits: ["Affine"]),
        .trait(name: "Affine", description: "Affine integration"),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/inset", branch: "main"),
        .package(url: "https://github.com/rule-codes/vector", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/linear",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/space",
            branch: "main",
            traits: ["Quantizer", "Scale"]
        ),
        .package(
            url: "https://github.com/rule-codes/scale",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/quantizer",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/tagged",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/affine",
            branch: "main",
            traits: [.trait(name: "Tagged", condition: .when(traits: ["Affine"])), .trait(name: "Vector", condition: .when(traits: ["Affine"]))]
        ),
        .package(url: "https://github.com/rule-codes/point", branch: "main", traits: [.trait(name: "Affine", condition: .when(traits: ["Affine"]))]),
        .package(url: "https://github.com/rule-codes/coordinate", branch: "main"),
        .package(url: "https://github.com/rule-codes/displacement", branch: "main"),
        .package(url: "https://github.com/rule-codes/translation", branch: "main"),
        .package(url: "https://github.com/rule-codes/segment", branch: "main"),
        .package(url: "https://github.com/rule-codes/orthotope", branch: "main"),
        .package(url: "https://github.com/rule-codes/size", branch: "main"),
        .package(url: "https://github.com/rule-codes/magnitude", branch: "main"),
        .package(url: "https://github.com/rule-codes/angle", branch: "main"),
        .package(url: "https://github.com/rule-codes/trigonometry", branch: "main"),
        .package(url: "https://github.com/rule-codes/numeric", branch: "main"),
        .package(url: "https://github.com/rule-codes/matrix", branch: "main"),
        .package(url: "https://github.com/rule-codes/direction", branch: "main"),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/boundary", branch: "main"),
    ],
    targets: [
        .target(
            name: "Geometry",
            dependencies: [
                .product(name: "Linear", package: "linear"),
                .product(name: "Vector", package: "vector"),
                .product(name: "Inset", package: "inset"),
                .product(name: "Space", package: "space"),
                .product(name: "Scale", package: "scale"),
                .product(name: "Quantizer", package: "quantizer"),
                .product(name: "Tagged", package: "tagged"),
                .product(name: "Affine", package: "affine"),
                .product(name: "Point", package: "point"),
                .product(name: "Coordinate", package: "coordinate"),
                .product(name: "Displacement", package: "displacement"),
                .product(name: "Translation", package: "translation"),
                .product(name: "Segment", package: "segment"),
                .product(name: "Orthotope", package: "orthotope"),
                .product(name: "Size", package: "size"),
                .product(name: "Magnitude", package: "magnitude"),
                .product(name: "Angle", package: "angle"),
                .product(name: "Trigonometry", package: "trigonometry"),
                .product(name: "Numeric", package: "numeric"),
                .product(name: "Matrix", package: "matrix"),
                .product(name: "Direction", package: "direction"),
                .product(name: "Cardinal", package: "cardinal"),
            ],
            path: "Sources/Geometry"
        ),
        .target(
            name: "Geometry Standard Library Integration",
            dependencies: [
                .target(name: "Geometry")
            ],
            path: "Sources/Geometry Standard Library Integration"
        ),
        .target(
            name: "Geometry Foundation Library Integration",
            dependencies: [
                .target(name: "Geometry"),
                .target(name: "Geometry Standard Library Integration"),
            ],
            path: "Sources/Geometry Foundation Library Integration"
        ),
        .target(
            name: "Geometry Test Support",
            dependencies: [
                .target(name: "Geometry")
            ],
            path: "Tests/Support"
        ),
        .testTarget(
            name: "Geometry Tests",
            dependencies: [
                .target(name: "Geometry")
            ],
            path: "Tests/Geometry Tests"
        ),
        .testTarget(
            name: "Geometry Affine Integration Tests",
            dependencies: [
                .target(name: "Geometry"), .target(name: "Geometry Test Support"), .product(name: "Affine", package: "affine"),
                .product(name: "Space", package: "space"), .product(name: "Linear", package: "linear"),
                .product(name: "Numeric", package: "numeric"),
                .product(name: "Quantizer", package: "quantizer"), .product(name: "Scale", package: "scale"),
                .product(name: "Displacement", package: "displacement"),
                .product(name: "Vector", package: "vector"), .product(name: "Segment", package: "segment"),
                .product(name: "Matrix", package: "matrix"), .product(name: "Direction", package: "direction"),
                .product(name: "Cardinal", package: "cardinal"),
            ],
            path: "Tests/Geometry Affine Integration Tests"
        ),
        .target(
            name: "Geometry Boundary",
            dependencies: [
                .target(name: "Geometry"),
                .product(name: "Boundary", package: "boundary"),
            ]
        ),
        .testTarget(
            name: "Geometry Boundary Tests",
            dependencies: [
                .target(name: "Geometry Boundary"),
                .target(name: "Geometry"),
                .product(name: "Boundary", package: "boundary"),
                .product(name: "Affine", package: "affine"),
                .product(name: "Tagged", package: "tagged"),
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
