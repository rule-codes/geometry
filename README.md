# geometry

Use this package when you compute with shapes in a coordinate space: points, lines, segments, rays, circles, ellipses, arcs, Bézier curves, polygons, rectangles and paths, and regions known by their signed distance.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/geometry", branch: "main")`
- `.product(name: "Geometry", package: "geometry")`
- `.product(name: "Geometry Boundary", package: "geometry")`, which needs `traits: ["Boundary"]` on the `.package` line

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `Geometry` (library)
- `Geometry Boundary` (library)

## Traits

- `Boundary`
- `Affine`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Geometry

- `Geometry` (enum)
- `Geometry.Annulus` (struct)
- `Geometry.Annulus.Boundary` (enum)
- `Geometry.Arc` (typealias)
- `Geometry.ArcLength` (typealias)
- `Geometry.Area` (typealias)
- `Geometry.Ball` (typealias)
- `Geometry.Bezier` (typealias)
- `Geometry.Boundary` (enum)
- `Geometry.Circle` (typealias)
- `Geometry.Circumference` (typealias)
- `Geometry.Cube` (typealias)
- `Geometry.Cuboid` (typealias)
- `Geometry.Curvature` (enum)
- `Geometry.Depth` (struct)
- `Geometry.Depth.Stride` (typealias)
- `Geometry.Diameter` (typealias)
- `Geometry.Direction` (enum)
- `Geometry.Distance` (typealias)
- `Geometry.Dx` (typealias)
- `Geometry.Dy` (typealias)
- `Geometry.Edges` (struct)
- `Geometry.Ellipse` (typealias)
- `Geometry.Height` (typealias)
- `Geometry.Hexagon` (typealias)
- `Geometry.Hypercube` (struct)
- `Geometry.Insets` (typealias)
- `Geometry.Length` (typealias)
- `Geometry.Line` (typealias)
- `Geometry.LineSegment` (typealias)
- `Geometry.Magnitude` (struct)
- `Geometry.Ngon` (struct)
- `Geometry.Orthotope` (struct)
- `Geometry.Path` (struct)
- `Geometry.Path.Error` (enum)
- `Geometry.Path.Segment` (enum)
- `Geometry.Path.Stroke` (struct)
- `Geometry.Path.Stroke.Cap` (enum)
- `Geometry.Path.Stroke.Cut` (enum)
- `Geometry.Path.Stroke.Join` (enum)
- `Geometry.Path.Subpath` (struct)
- `Geometry.Pentagon` (typealias)
- `Geometry.Perimeter` (typealias)
- `Geometry.Planar` (typealias)
- `Geometry.Point` (struct)
- `Geometry.Point.Component` (typealias)
- `Geometry.Point.Frame` (typealias)
- `Geometry.Polygon` (typealias)
- `Geometry.Polyline` (enum)
- `Geometry.Polyline.Closure` (enum)
- `Geometry.Quadrilateral` (typealias)
- `Geometry.Radial` (struct)
- `Geometry.Radial.Join` (enum)
- `Geometry.Radius` (typealias)
- `Geometry.Ray` (typealias)
- `Geometry.Rectangle` (typealias)
- `Geometry.Region` (enum)
- `Geometry.Region.Sample` (struct)
- `Geometry.Region.Sample.Side` (enum)
- `Geometry.Size` (struct)
- `Geometry.Sphere` (typealias)
- `Geometry.Square` (typealias)
- `Geometry.Star` (struct)
- `Geometry.Superellipse` (struct)
- `Geometry.Triangle` (typealias)
- `Geometry.Vector` (typealias)
- `Geometry.Width` (typealias)
- `Geometry.X` (typealias)
- `Geometry.Y` (typealias)
- `Geometry.Z` (typealias)
