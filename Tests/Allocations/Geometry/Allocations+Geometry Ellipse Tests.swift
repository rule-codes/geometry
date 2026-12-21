#if (os(macOS) || os(Linux)) && !DEBUG
    import Angle
    import Benchmark
    import Cardinal
    import Geometry
    import Matrix
    import Testing

    extension Allocations {
        @Test
        func `Geometry ellipse counted by hand`() throws {
            typealias G = Geometry<Swift.Double, Swift.Int>
            let center = G.Point<2>(x: 0, y: 0)
            let point = G.Point<2>(x: 1, y: 0.5)
            let vector = G.Vector<2>(dx: 1, dy: 2)
            let affine = G.Point<2>.cartesian
            let semiaxes: G.Ellipse.Semiaxes = try .init(major: 3, minor: 2)
            let circle = try G.Circle(center: center, radius: 2)
            let ellipse = G.Ellipse(center: center, semiaxes: semiaxes)
            Self.record("Ellipse.init(center:semiaxes:)", expected: 0) {
                Benchmark.consume(G.Ellipse(center: center, semiaxes: semiaxes))
            }
            Self.record("Ellipse.init(center:semiaxes:orientation:)", expected: 1) {
                Benchmark.consume(G.Ellipse(center: center, semiaxes: semiaxes, orientation: .pi.half))
            }
            Self.record("Ellipse.init(_:)", expected: 0) { Benchmark.consume(G.Ellipse(circle)) }
            Self.record("Ellipse.orientation(_:)", expected: 1) { Benchmark.consume(G.Ellipse.orientation(.pi.half)) }
            Self.record("Ellipse.orientation.angle", expected: 0) { Benchmark.consume(ellipse.orientation.angle) }
            Self.record("Ellipse.semiaxis(_:)", expected: 0) { Benchmark.consume(ellipse.semiaxis(.major)) }
            Self.record("Ellipse.axis(_:)", expected: 0) { Benchmark.consume(ellipse.axis(.major)) }
            Self.record("Ellipse.eccentricity", expected: 0) { Benchmark.consume(ellipse.eccentricity) }
            Self.record("Ellipse.focalDistance", expected: 0) { Benchmark.consume(ellipse.focalDistance) }
            Self.record("Ellipse.perimeter", expected: 0) { Benchmark.consume(ellipse.perimeter) }
            Self.record("Ellipse.isCircle", expected: 0) { Benchmark.consume(ellipse.isCircle) }
            Self.record("Ellipse.translated(by:using:)", expected: 0) {
                Benchmark.consume(ellipse.translated(by: vector, using: affine))
            }
            Self.record("Ellipse.scaled(by:)", expected: 0) { Benchmark.consume(ellipse.scaled(by: 2)) }
            Self.record("Ellipse.rotated(by:)", expected: 1) { Benchmark.consume(ellipse.rotated(by: .pi.half)) }
            Self.record("Ellipse.foci", expected: 0) { Benchmark.consume(ellipse.foci) }
            Self.record("Ellipse.area", expected: 0) { Benchmark.consume(ellipse.area) }
            Self.record("Ellipse.point(at:)", expected: 0) { Benchmark.consume(ellipse.point(at: .pi.half)) }
            Self.record("Ellipse.vertices(count:)", expected: 1) { Benchmark.consume(ellipse.vertices(count: 8 as Cardinal)) }
            Self.record("Ellipse.tangent(at:)", expected: 0) { Benchmark.consume(ellipse.tangent(at: .pi.half)) }
            Self.record("Ellipse.contains(_:)", expected: 0) { Benchmark.consume(ellipse.contains(point)) }
            Self.record("Ellipse.boundingBox", expected: 0) { Benchmark.consume(ellipse.boundingBox) }
            Self.record("Geometry.area(of: Ellipse)", expected: 0) { Benchmark.consume(G.area(of: ellipse)) }
            Self.record("Geometry.contains(_: Ellipse, point: Point<2>)", expected: 0) {
                Benchmark.consume(G.contains(ellipse, point: point))
            }
            Self.record("Geometry.point(of: Ellipse, at: Angle.Radian.Value<Scalar>)", expected: 0) {
                Benchmark.consume(G.point(of: ellipse, at: .pi.half))
            }
        }

        @Test
        func `Geometry elliptical arc counted by hand`() throws {
            typealias G = Geometry<Swift.Double, Swift.Int>
            let center = G.Point<2>(x: 0, y: 0)
            let point = G.Point<2>(x: 1, y: 0.5)
            let vector = G.Vector<2>(dx: 1, dy: 2)
            let affine = G.Point<2>.cartesian
            let semiaxes: G.Ellipse.Semiaxes = try .init(major: 3, minor: 2)
            let arc = try #require(G.Ellipse.Arc(center: center, semiaxes: semiaxes, orientation: .zero, start: .zero, end: .pi.half))
            Self.record("Ellipse.Arc.init(center:semiaxes:orientation:start:end:)", expected: 0) {
                Benchmark.consume(G.Ellipse.Arc(center: center, semiaxes: semiaxes, orientation: .zero, start: .zero, end: .pi.half))
            }
            Self.record("Ellipse.Arc.semiaxis(_:)", expected: 0) { Benchmark.consume(arc.semiaxis(.major)) }
            Self.record("Ellipse.Arc.orientation", expected: 0) { Benchmark.consume(arc.orientation) }
            Self.record("Ellipse.Arc.center", expected: 0) { Benchmark.consume(arc.center) }
            Self.record("Ellipse.Arc.semiaxes", expected: 0) { Benchmark.consume(arc.semiaxes) }
            Self.record("Ellipse.Arc.orientation.angle", expected: 0) { Benchmark.consume(arc.orientation.angle) }
            Self.record("Ellipse.Arc.start", expected: 0) { Benchmark.consume(arc.start) }
            Self.record("Ellipse.Arc.end", expected: 0) { Benchmark.consume(arc.end) }
            Self.record("Ellipse.Arc.sweep", expected: 0) { Benchmark.consume(arc.sweep) }
            Self.record("Ellipse.Arc.isCounterClockwise", expected: 0) { Benchmark.consume(arc.isCounterClockwise) }
            Self.record("Ellipse.Arc.isFullEllipse", expected: 0) { Benchmark.consume(arc.isFullEllipse) }
            Self.record("Ellipse.Arc.point(at:)", expected: 0) { Benchmark.consume(arc.point(at: 0.5)) }
            Self.record("Ellipse.Arc.tangent(at:)", expected: 0) { Benchmark.consume(arc.tangent(at: 0.5)) }
            Self.record("Ellipse.Arc.length(segments:)", expected: 0) { Benchmark.consume(arc.length(segments: 16 as Cardinal)) }
            Self.record("Ellipse.Arc.boundingBox", expected: 0) { Benchmark.consume(arc.boundingBox) }
            Self.record("Ellipse.Arc.contains(_:)", expected: 0) { Benchmark.consume(arc.contains(point)) }
            Self.record("Ellipse.Arc.translated(by:using:)", expected: 0) {
                Benchmark.consume(arc.translated(by: vector, using: affine))
            }
            Self.record("Ellipse.Arc.scaled(by:)", expected: 0) { Benchmark.consume(arc.scaled(by: 2)) }
        }

        @Test
        func `Geometry elliptical arc conversions counted by hand`() throws {
            typealias G = Geometry<Swift.Double, Swift.Int>
            let center = G.Point<2>(x: 0, y: 0)
            let end = G.Point<2>(x: 10, y: 0)
            let map = Matrix<2, 3, Swift.Double>(rows: [[2, 0, 1], [0, 3, -1]])
            let semiaxes: G.Ellipse.Semiaxes = try .init(major: 3, minor: 2)
            let circular = try #require(G.Arc(center: center, radius: 2, start: .zero, end: .pi.half))
            let arc = try #require(G.Ellipse.Arc(center: center, semiaxes: semiaxes, orientation: .zero, start: .zero, end: .pi.half))
            Self.record("Ellipse.Arc.init(from:to:rx:ry:xAxisOrientation:extent:direction:)", expected: 0) {
                Benchmark.consume(
                    G.Ellipse.Arc(from: center, to: end, rx: 5, ry: 5, xAxisOrientation: .zero, extent: .minor, direction: .positive)
                )
            }
            Self.record("Ellipse.Arc.init(_:)", expected: 0) { Benchmark.consume(G.Ellipse.Arc(circular)) }
            Self.record("Ellipse.Arc.transformed(by:to:)", expected: 0) {
                Benchmark.consume(arc.transformed(by: map, to: Swift.Int.self))
            }
            Self.record("Ellipse.Arc.transformed(by:)", expected: 0) { Benchmark.consume(arc.transformed(by: map)) }
        }
    }
#endif
