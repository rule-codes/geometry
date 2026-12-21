#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Cardinal
    import Geometry
    import Matrix
    import Testing

    extension Allocations {
        @Test
        func `Geometry bezier counted by hand`() throws {
            typealias G = Geometry<Swift.Double, Swift.Int>
            let start = G.Point<2>(x: 0, y: 0)
            let control1 = G.Point<2>(x: 1, y: 2)
            let control2 = G.Point<2>(x: 3, y: 2)
            let end = G.Point<2>(x: 4, y: 0)
            let vector = G.Vector<2>(dx: 1, dy: 2)
            let map = Matrix<2, 3, Swift.Double>(rows: [[2, 0, 1], [0, 3, -1]])
            let affine = G.Point<2>.cartesian
            let bezier = G.Bezier.cubic(from: start, control1: control1, control2: control2, to: end)
            let circle = try G.Circle(center: start, radius: 2)
            let ellipse = G.Ellipse(center: start, semiaxes: try .init(major: 2, minor: 2))
            Self.record("Bezier.linear(from:to:)", expected: 1) { Benchmark.consume(G.Bezier.linear(from: start, to: end)) }
            Self.record("Bezier.quadratic(from:control:to:)", expected: 1) {
                Benchmark.consume(G.Bezier.quadratic(from: start, control: control1, to: end))
            }
            Self.record("Bezier.cubic(from:control1:control2:to:)", expected: 1) {
                Benchmark.consume(G.Bezier.cubic(from: start, control1: control1, control2: control2, to: end))
            }
            Self.record("Bezier.point(at:)", expected: 1) { Benchmark.consume(bezier.point(at: 0.5)) }
            Self.record("Bezier.derivative(at:)", expected: 1) { Benchmark.consume(bezier.derivative(at: 0.5)) }
            Self.record("Bezier.tangent(at:)", expected: 1) { Benchmark.consume(bezier.tangent(at: 0.5)) }
            Self.record("Bezier.normal(at:)", expected: 1) { Benchmark.consume(bezier.normal(at: 0.5)) }
            Self.record("Bezier.split(at:)", expected: 5) { Benchmark.consume(bezier.split(at: 0.5)) }
            Self.record("Bezier.subdivide(into:)", expected: 6) { Benchmark.consume(bezier.subdivide(into: 4 as Cardinal)) }
            Self.record("Bezier.boundingBoxConservative", expected: 0) { Benchmark.consume(bezier.boundingBoxConservative) }
            Self.record("Bezier.length(segments:)", expected: 16) { Benchmark.consume(bezier.length(segments: 16 as Cardinal)) }
            Self.record("Bezier.translated(by:using:)", expected: 1) {
                Benchmark.consume(bezier.translated(by: vector, using: affine))
            }
            Self.record("Bezier.scaled(by:)", expected: 1) { Benchmark.consume(bezier.scaled(by: 2)) }
            Self.record("Bezier.scaled(by:about:)", expected: 1) { Benchmark.consume(bezier.scaled(by: 2, about: end)) }
            Self.record("Bezier.approximating(_: Ball::Ball<Point, Point.Component>)", expected: 5) {
                Benchmark.consume(G.Bezier.approximating(circle))
            }
            Self.record("Bezier.approximating(_: Ellipse::Ellipse<Point, Point.Component, Point.Component>)", expected: 5) {
                Benchmark.consume(G.Bezier.approximating(ellipse))
            }
            Self.record("Bezier.transformed(by:to:)", expected: 1) {
                Benchmark.consume(bezier.transformed(by: map, to: Swift.Int.self))
            }
            Self.record("Bezier.transformed(by:)", expected: 1) { Benchmark.consume(bezier.transformed(by: map)) }
            Self.record("Geometry.point(of: Bezier, at: Scale<1, Scalar>)", expected: 1) { Benchmark.consume(G.point(of: bezier, at: 0.5)) }
            Self.record("Geometry.derivative(of:at:)", expected: 1) { Benchmark.consume(G.derivative(of: bezier, at: 0.5)) }
        }
    }
#endif
