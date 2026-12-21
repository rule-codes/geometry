#if (os(macOS) || os(Linux)) && !DEBUG
    import Angle
    import Benchmark
    import Geometry
    import Testing

    extension Allocations {
        @Test
        func `Geometry ball counted by hand`() throws {
            typealias G = Geometry<Swift.Double, Swift.Int>
            let center = G.Point<2>(x: 0, y: 0)
            let point = G.Point<2>(x: 1, y: 0.5)
            let vector = G.Vector<2>(dx: 1, dy: 2)
            let affine = G.Point<2>.cartesian
            let circle = try G.Circle(center: center, radius: 2)
            let other = try G.Circle(center: G.Point<2>(x: 3, y: 0), radius: 2)
            let ellipse = G.Ellipse(center: center, semiaxes: try .init(major: 2, minor: 2))
            let triangle = G.Triangle(a: .init(x: 0, y: 0), b: .init(x: 4, y: 0), c: .init(x: 2, y: 3))
            let line = try G.Line(point: center, direction: G.Vector<2>(dx: 1, dy: 0))
            Self.record("Ball.init(_:)", expected: 0) { Benchmark.consume(G.Circle(ellipse)) }
            Self.record("Ball.init(radius:)", expected: 0) {
                do { Benchmark.consume(try G.Circle(radius: 2)) } catch {}
            }
            Self.record("Ball.measure", expected: 0) { Benchmark.consume(circle.measure) }
            Self.record("Ball.diameter", expected: 0) { Benchmark.consume(circle.diameter) }
            Self.record("Ball.circumference", expected: 0) { Benchmark.consume(circle.circumference) }
            Self.record("Ball.area", expected: 0) { Benchmark.consume(circle.area) }
            Self.record("Ball.boundingBox", expected: 0) { Benchmark.consume(circle.boundingBox) }
            Self.record("Ball.contains(_: Point)", expected: 0) { Benchmark.consume(circle.contains(point)) }
            Self.record("Ball.contains(_: Ball)", expected: 0) { Benchmark.consume(circle.contains(other)) }
            Self.record("Ball.contains(_:boundary:)", expected: 0) {
                Benchmark.consume(circle.contains(point, boundary: .included))
            }
            Self.record("Ball.intersects(_:)", expected: 0) { Benchmark.consume(circle.intersects(other)) }
            Self.record("Ball.intersection(with: Line::Line<Point, Linear<Point.Component, Point.Frame>.Vector<2>>)", expected: 1) {
                Benchmark.consume(circle.intersection(with: line))
            }
            Self.record("Ball.intersection(with: Ball)", expected: 1) { Benchmark.consume(circle.intersection(with: other)) }
            Self.record("Ball.translated(by:using:)", expected: 0) {
                Benchmark.consume(circle.translated(by: vector, using: affine))
            }
            Self.record("Ball.scaled(by:)", expected: 0) { Benchmark.consume(circle.scaled(by: 2)) }
            Self.record("Ball.scaled(by:about:)", expected: 0) { Benchmark.consume(circle.scaled(by: 2, about: point)) }
            Self.record("Ball.incircle(of:)", expected: 0) { Benchmark.consume(G.Circle.incircle(of: triangle)) }
            Self.record("Ball.circumcircle(of:)", expected: 0) { Benchmark.consume(G.Circle.circumcircle(of: triangle)) }
            Self.record("Ball.point(at:)", expected: 0) { Benchmark.consume(circle.point(at: .pi.half)) }
            Self.record("Ball.tangent(at:)", expected: 0) { Benchmark.consume(circle.tangent(at: .pi.half)) }
            Self.record("Ball.closest(to:)", expected: 0) { Benchmark.consume(circle.closest(to: point)) }
            Self.record("Ball.bezierCurves", expected: 5) { Benchmark.consume(circle.bezierCurves) }
        }

        @Test
        func `Geometry ball functions counted by hand`() throws {
            typealias G = Geometry<Swift.Double, Swift.Int>
            let center = G.Point<2>(x: 0, y: 0)
            let point = G.Point<2>(x: 1, y: 0.5)
            let circle = try G.Circle(center: center, radius: 2)
            let other = try G.Circle(center: G.Point<2>(x: 3, y: 0), radius: 2)
            let line = try G.Line(point: center, direction: G.Vector<2>(dx: 1, dy: 0))
            let sphere = try G.Sphere(center: G.Point<3>(x: 0, y: 0, z: 0), radius: 2)
            Self.record("Geometry.area(of: Circle)", expected: 0) { Benchmark.consume(G.area(of: circle)) }
            Self.record("Geometry.contains(_: Circle, point: Point<2>)", expected: 0) { Benchmark.consume(G.contains(circle, point: point)) }
            Self.record("Geometry.contains(_: Circle, _: Circle)", expected: 0) { Benchmark.consume(G.contains(circle, other)) }
            Self.record("Geometry.intersects(_: Circle, _: Circle)", expected: 0) { Benchmark.consume(G.intersects(circle, other)) }
            Self.record("Geometry.intersection(_: Circle, _: Circle)", expected: 1) { Benchmark.consume(G.intersection(circle, other)) }
            Self.record("Geometry.area(of: Sphere)", expected: 0) { Benchmark.consume(G.area(of: sphere)) }
            Self.record("Geometry.bounds(of: Circle)", expected: 0) { Benchmark.consume(G.bounds(of: circle)) }
            Self.record("Geometry.intersection(_: Circle, _: Line)", expected: 1) { Benchmark.consume(G.intersection(circle, line)) }
            Self.record("Geometry.volume(of:)", expected: 0) { Benchmark.consume(G.volume(of: sphere)) }
        }
    }
#endif
