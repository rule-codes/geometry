#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Geometry
    import Testing

    extension Allocations {
        @Test
        func `Geometry line counted by hand`() throws {
            typealias G = Geometry<Swift.Double, Swift.Int>
            let start = G.Point<2>(x: 0, y: 0)
            let end = G.Point<2>(x: 4, y: 2)
            let point = G.Point<2>(x: 1, y: 3)
            let segment = G.LineSegment(start: start, end: end)
            let line = try G.Line(from: start, to: end)
            let other = try G.Line(from: G.Point<2>(x: 0, y: 2), to: G.Point<2>(x: 4, y: 0))
            let triangle = G.Triangle(a: .init(x: 0, y: -1), b: .init(x: 4, y: -1), c: .init(x: 2, y: 3))
            Self.record("Line.init(from:to:)", expected: 0) {
                do { Benchmark.consume(try G.Line(from: start, to: end)) } catch {}
            }
            Self.record("Line.init(extending:)", expected: 0) {
                do { Benchmark.consume(try G.Line(extending: segment)) } catch {}
            }
            Self.record("Line.normalizedDirection", expected: 0) { Benchmark.consume(line.normalizedDirection) }
            Self.record("Line.point(at:)", expected: 0) { Benchmark.consume(line.point(at: 0.5)) }
            Self.record("Line.distance(to:)", expected: 0) { Benchmark.consume(line.distance(to: point)) }
            Self.record("Line.intersection(with:)", expected: 0) { Benchmark.consume(line.intersection(with: other)) }
            Self.record("Line.projection(of:)", expected: 0) { Benchmark.consume(line.projection(of: point)) }
            Self.record("Line.reflection(of:)", expected: 0) { Benchmark.consume(line.reflection(of: point)) }
            Self.record("Line.intersections(with:)", expected: 1) { Benchmark.consume(line.intersections(with: triangle)) }
            Self.record("Linear.Vector.init(from:)", expected: 0) {
                Benchmark.consume(Linear<Swift.Double, Swift.Int>.Vector<2>(from: segment))
            }
            Self.record("__GeometryPlanar.distance(to:)", expected: 0) { Benchmark.consume(Self.planarDistance(start, end)) }
        }

        static func planarDistance<P: __GeometryPlanar>(_ a: P, _ b: P) -> P.Plane.Length where P.Component: FloatingPoint {
            a.distance(to: b)
        }

        @Test
        func `Geometry segment functions counted by hand`() throws {
            typealias G = Geometry<Swift.Double, Swift.Int>
            let start = G.Point<2>(x: 0, y: 0)
            let end = G.Point<2>(x: 4, y: 2)
            let point = G.Point<2>(x: 1, y: 3)
            let segment = G.LineSegment(start: start, end: end)
            let line = try G.Line(from: start, to: end)
            let triangle = G.Triangle(a: .init(x: 0, y: -1), b: .init(x: 4, y: -1), c: .init(x: 2, y: 3))
            let crossing = G.LineSegment(start: G.Point<2>(x: 0, y: 2), end: G.Point<2>(x: 4, y: 0))
            let otherLine = try G.Line(from: G.Point<2>(x: 0, y: 2), to: G.Point<2>(x: 4, y: 0))
            Self.record("Geometry.vector(of:)", expected: 0) { Benchmark.consume(G.vector(of: segment)) }
            Self.record("Geometry.line(extending:)", expected: 0) {
                do { Benchmark.consume(try G.line(extending: segment)) } catch {}
            }
            Self.record("Geometry.length(of:)", expected: 0) { Benchmark.consume(G.length(of: segment)) }
            Self.record("Geometry.midpoint(of:)", expected: 0) { Benchmark.consume(G.midpoint(of: segment)) }
            Self.record("Geometry.point(on:at:)", expected: 0) { Benchmark.consume(G.point(on: segment, at: 0.5)) }
            Self.record("Geometry.intersections(of:with:)", expected: 1) {
                Benchmark.consume(G.intersections(of: segment, with: triangle))
            }
            Self.record("Geometry.distance(from: Line, to: Point<2>)", expected: 0) {
                Benchmark.consume(G.distance(from: line, to: point))
            }
            Self.record("Geometry.distance(from: LineSegment, to: Point<2>)", expected: 0) {
                Benchmark.consume(G.distance(from: segment, to: point))
            }
            Self.record("Geometry.intersects(_: LineSegment, _: LineSegment)", expected: 0) {
                Benchmark.consume(G.intersects(segment, crossing))
            }
            Self.record("Geometry.intersection(_: LineSegment, _: LineSegment)", expected: 0) {
                Benchmark.consume(G.intersection(segment, crossing))
            }
            Self.record("Geometry.intersection(_: Line, _: Line)", expected: 0) {
                Benchmark.consume(G.intersection(line, otherLine))
            }
            Self.record("Geometry.projection(of:onto:)", expected: 0) { Benchmark.consume(G.projection(of: point, onto: line)) }
        }

        @Test
        func `Geometry ray counted by hand`() throws {
            typealias G = Geometry<Swift.Double, Swift.Int>
            let origin = G.Point<2>(x: 0, y: 0)
            let through = G.Point<2>(x: 4, y: 2)
            let point = G.Point<2>(x: 1, y: 3)
            let ray = try G.Ray(from: origin, through: through)
            let line = try G.Line(from: G.Point<2>(x: 0, y: 2), to: G.Point<2>(x: 4, y: 0))
            let otherRay = try G.Ray(from: G.Point<2>(x: 0, y: 2), through: G.Point<2>(x: 4, y: 0))
            let segment = G.LineSegment(start: G.Point<2>(x: 0, y: 2), end: G.Point<2>(x: 4, y: 0))
            let circle = try G.Circle(center: G.Point<2>(x: 2, y: 1), radius: 2)
            let triangle = G.Triangle(a: .init(x: 1, y: -1), b: .init(x: 4, y: -1), c: .init(x: 2, y: 3))
            Self.record("Ray.init(from:through:)", expected: 0) {
                do { Benchmark.consume(try G.Ray(from: origin, through: through)) } catch {}
            }
            Self.record("Ray.init(origin:in:)", expected: 0) {
                do { Benchmark.consume(try G.Ray(origin: origin, in: .right)) } catch {}
            }
            Self.record("Ray.unitDirection", expected: 0) { Benchmark.consume(ray.unitDirection) }
            Self.record("Ray.point(at:)", expected: 0) { Benchmark.consume(ray.point(at: 0.5)) }
            Self.record("Ray.contains(_:)", expected: 0) { Benchmark.consume(ray.contains(point)) }
            Self.record("Ray.distance(to:)", expected: 0) { Benchmark.consume(ray.distance(to: point)) }
            Self.record("Ray.closest(to:)", expected: 0) { Benchmark.consume(ray.closest(to: point)) }
            Self.record("Ray.intersection(with: Ray)", expected: 0) { Benchmark.consume(ray.intersection(with: otherRay)) }
            Self.record("Ray.intersection(with: Point.Plane.Line)", expected: 0) { Benchmark.consume(ray.intersection(with: line)) }
            Self.record("Ray.intersection(with: Segment::Segment<Point>)", expected: 0) {
                Benchmark.consume(ray.intersection(with: segment))
            }
            Self.record("Ray.intersection(with: Ball::Ball<Point, Point.Component>)", expected: 3) {
                Benchmark.consume(ray.intersection(with: circle))
            }
            Self.record("Geometry.point(of: Ray, at: Scale<1, Scalar>)", expected: 0) { Benchmark.consume(G.point(of: ray, at: 0.5)) }
            Self.record("Geometry.contains(_: Ray, point: Point<2>)", expected: 0) { Benchmark.consume(G.contains(ray, point: point)) }
            Self.record("Geometry.distance(from: Ray, to: Point<2>)", expected: 0) { Benchmark.consume(G.distance(from: ray, to: point)) }
            Self.record("Ray.intersections(with:)", expected: 1) { Benchmark.consume(ray.intersections(with: triangle)) }
        }

        @Test
        func `Geometry polygon counted by hand`() throws {
            typealias G = Geometry<Swift.Double, Swift.Int>
            let vector = G.Vector<2>(dx: 1, dy: 2)
            let affine = G.Point<2>.cartesian
            let point = G.Point<2>(x: 1, y: 1)
            let polygon = try G.Polygon(vertices: [
                .init(x: 0, y: 0), .init(x: 4, y: 0), .init(x: 4, y: 3), .init(x: 0, y: 3),
            ])
            let rectangle = G.Rectangle(llx: 0, lly: 0, urx: 4, ury: 2)
            let other = G.Rectangle(llx: 1, lly: 1, urx: 5, ury: 3)
            Self.record("Polygon.shoelace", expected: 0) { Benchmark.consume(polygon.shoelace) }
            Self.record("Polygon.area", expected: 0) { Benchmark.consume(polygon.area) }
            Self.record("Polygon.perimeter", expected: 0) { Benchmark.consume(polygon.perimeter) }
            Self.record("Polygon.centroid", expected: 0) { Benchmark.consume(polygon.centroid) }
            Self.record("Polygon.boundingBox", expected: 0) { Benchmark.consume(polygon.boundingBox) }
            Self.record("Polygon.isConvex", expected: 0) { Benchmark.consume(polygon.isConvex) }
            Self.record("Polygon.isCounterClockwise", expected: 0) { Benchmark.consume(polygon.isCounterClockwise) }
            Self.record("Polygon.isClockwise", expected: 0) { Benchmark.consume(polygon.isClockwise) }
            Self.record("Polygon.contains(_:)", expected: 0) { Benchmark.consume(polygon.contains(point)) }
            Self.record("Polygon.isOnBoundary(_:)", expected: 0) { Benchmark.consume(polygon.isOnBoundary(point)) }
            Self.record("Polygon.translated(by:using:)", expected: 1) {
                Benchmark.consume(polygon.translated(by: vector, using: affine))
            }
            Self.record("Polygon.scaled(by:)", expected: 1) { Benchmark.consume(polygon.scaled(by: 2)) }
            Self.record("Polygon.scaled(by:about:)", expected: 1) { Benchmark.consume(polygon.scaled(by: 2, about: point)) }
            Self.record("Polygon.triangulate()", expected: 2) { Benchmark.consume(polygon.triangulate()) }
            Self.record("Geometry.shoelace(of: Polygon)", expected: 0) { Benchmark.consume(G.shoelace(of: polygon)) }
            Self.record("Geometry.perimeter(of: Polygon)", expected: 0) { Benchmark.consume(G.perimeter(of: polygon)) }
            Self.record("Geometry.centroid(of: Polygon)", expected: 0) { Benchmark.consume(G.centroid(of: polygon)) }
            Self.record("Geometry.area(of: Polygon)", expected: 0) { Benchmark.consume(G.area(of: polygon)) }
            Self.record("Geometry.union(_:_:)", expected: 0) { Benchmark.consume(G.union(rectangle, other)) }
        }
    }
#endif
