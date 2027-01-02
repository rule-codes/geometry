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
        .library(name: "Geometry Boundary", targets: ["Geometry Boundary"]),
        .library(
            name: "Geometry Test Support",
            targets: ["Geometry Test Support"]
        ),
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
        .package(url: "https://github.com/rule-codes/displacement", branch: "main"),
        .package(url: "https://github.com/rule-codes/segment", branch: "main"),
        .package(url: "https://github.com/rule-codes/orthotope", branch: "main"),
        .package(url: "https://github.com/rule-codes/size", branch: "main"),
        .package(url: "https://github.com/rule-codes/magnitude", branch: "main"),
        .package(url: "https://github.com/rule-codes/angle", branch: "main"),
        .package(url: "https://github.com/rule-codes/rotation", branch: "main"),
        .package(url: "https://github.com/rule-codes/trigonometry", branch: "main"),
        .package(url: "https://github.com/rule-codes/numeric", branch: "main"),
        .package(url: "https://github.com/rule-codes/matrix", branch: "main"),
        .package(url: "https://github.com/rule-codes/direction", branch: "main"),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/finite", branch: "main"),
        .package(url: "https://github.com/rule-codes/boundary", branch: "main"),
        .package(url: "https://github.com/rule-codes/line", branch: "main"),
        .package(url: "https://github.com/rule-codes/ray", branch: "main"),
        .package(url: "https://github.com/rule-codes/ball", branch: "main"),
        .package(url: "https://github.com/rule-codes/arc", branch: "main"),
        .package(url: "https://github.com/rule-codes/ellipse", branch: "main"),
        .package(url: "https://github.com/rule-codes/bezier", branch: "main"),
        .package(url: "https://github.com/rule-codes/polygon", branch: "main"),
        .package(url: "https://github.com/rule-codes/random", branch: "main"),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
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
                .product(name: "Displacement", package: "displacement"),
                .product(name: "Segment", package: "segment"),
                .product(name: "Orthotope", package: "orthotope"),
                .product(name: "Size", package: "size"),
                .product(name: "Magnitude", package: "magnitude"),
                .product(name: "Angle", package: "angle"),
                .product(name: "Rotation", package: "rotation"),
                .product(name: "Trigonometry", package: "trigonometry"),
                .product(name: "Numeric", package: "numeric"),
                .product(name: "Matrix", package: "matrix"),
                .product(name: "Direction", package: "direction"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Finite", package: "finite"),
                .product(name: "Line", package: "line"),
                .product(name: "Ray", package: "ray"),
                .product(name: "Ball", package: "ball"),
                .product(name: "Arc", package: "arc"),
                .product(name: "Ellipse", package: "ellipse"),
                .product(name: "Bezier", package: "bezier"),
                .product(name: "Polygon", package: "polygon"),
            ],
            path: "Sources/Geometry"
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
                .target(name: "Geometry Test Support"),
                .target(name: "Geometry"),
                .product(name: "Affine", package: "affine"),
                .product(name: "Space", package: "space"),
                .product(name: "Linear", package: "linear"),
                .product(name: "Numeric", package: "numeric"),
                .product(name: "Quantizer", package: "quantizer"),
                .product(name: "Scale", package: "scale"),
                .product(name: "Displacement", package: "displacement"),
                .product(name: "Vector", package: "vector"),
                .product(name: "Segment", package: "segment"),
                .product(name: "Matrix", package: "matrix"),
                .product(name: "Direction", package: "direction"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Angle", package: "angle"),
                .product(name: "Rotation", package: "rotation"),
                .product(name: "Random", package: "random", condition: .when(traits: ["Affine"])),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ],
            path: "Tests/Geometry Tests"
        ),
        .target(
            name: "Geometry Boundary",
            dependencies: [
                .target(name: "Geometry"),
                .product(name: "Boundary", package: "boundary", condition: .when(traits: ["Boundary"])),
            ]
        ),
        .testTarget(
            name: "Geometry Boundary Tests",
            dependencies: [
                .target(name: "Geometry Boundary"),
                .target(name: "Geometry"),
                .product(name: "Boundary", package: "boundary", condition: .when(traits: ["Boundary"])),
                .product(name: "Affine", package: "affine", condition: .when(traits: ["Boundary"])),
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
