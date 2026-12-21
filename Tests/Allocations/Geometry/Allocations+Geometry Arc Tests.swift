#if (os(macOS) || os(Linux)) && !DEBUG
    import Angle
    import Benchmark
    import Cardinal
    import Geometry
    import Matrix
    import Testing

    extension Allocations {
        @Test
        func `Geometry arc counted by hand`() throws {
            typealias G = Geometry<Swift.Double, Swift.Int>
            let center = G.Point<2>(x: 0, y: 0)
            let point = G.Point<2>(x: 2, y: 0)
            let vector = G.Vector<2>(dx: 1, dy: 2)
            let map = Matrix<2, 3, Swift.Double>(rows: [[2, 0, 1], [0, 3, -1]])
            let affine = G.Point<2>.cartesian
            let arc = try #require(G.Arc(center: center, radius: 2, start: .zero, end: .pi.half))
            Self.record("Arc.init(center:radius:start:end:)", expected: 0) {
                Benchmark.consume(G.Arc(center: center, radius: 2, start: .zero, end: .pi.half))
            }
            Self.record("Arc.start", expected: 0) { Benchmark.consume(arc.start) }
            Self.record("Arc.end", expected: 0) { Benchmark.consume(arc.end) }
            Self.record("Arc.sweep", expected: 0) { Benchmark.consume(arc.sweep) }
            Self.record("Arc.map(_:)", expected: 0) { Benchmark.consume(arc.map { $0 }) }
            Self.record("Arc.semicircle(center:radius:start:)", expected: 0) {
                Benchmark.consume(G.Arc.semicircle(center: center, radius: 2))
            }
            Self.record("Arc.circle(center:radius:)", expected: 0) {
                Benchmark.consume(G.Arc.circle(center: center, radius: 2))
            }
            Self.record("Arc.quadrant(center:radius:start:)", expected: 0) {
                Benchmark.consume(G.Arc.quadrant(center: center, radius: 2))
            }
            Self.record("Arc.measure", expected: 0) { Benchmark.consume(arc.measure) }
            Self.record("Arc.isCounterClockwise", expected: 0) { Benchmark.consume(arc.isCounterClockwise) }
            Self.record("Arc.isFullCircle", expected: 0) { Benchmark.consume(arc.isFullCircle) }
            Self.record("Arc.point(at:)", expected: 0) { Benchmark.consume(arc.point(at: 0.5)) }
            Self.record("Arc.tangent(at:)", expected: 0) { Benchmark.consume(arc.tangent(at: 0.5)) }
            Self.record("Arc.length", expected: 0) { Benchmark.consume(arc.length) }
            Self.record("Arc.boundingBox", expected: 0) { Benchmark.consume(arc.boundingBox) }
            Self.record("Arc.contains(_:)", expected: 0) { Benchmark.consume(arc.contains(point)) }
            Self.record("Arc.translated(by:using:)", expected: 0) {
                Benchmark.consume(arc.translated(by: vector, using: affine))
            }
            Self.record("Arc.scaled(by:)", expected: 0) { Benchmark.consume(arc.scaled(by: 2)) }
            Self.record("Arc.transformed(by:to:)", expected: 1) {
                Benchmark.consume(arc.transformed(by: map, to: Swift.Int.self))
            }
            Self.record("Arc.transformed(by:)", expected: 1) { Benchmark.consume(arc.transformed(by: map)) }
            Self.record("Geometry.bounds(of: Arc)", expected: 0) { Benchmark.consume(G.bounds(of: arc)) }
        }

        @Test
        func `Geometry bezier lists counted by hand`() throws {
            typealias G = Geometry<Swift.Double, Swift.Int>
            let center = G.Point<2>(x: 0, y: 0)
            let arc = try #require(G.Arc(center: center, radius: 2, start: .zero, end: .pi.half))
            let elliptical = try #require(
                G.Ellipse.Arc(
                    center: center,
                    semiaxes: try .init(major: 3, minor: 2),
                    orientation: .zero,
                    start: .zero,
                    end: .pi.half
                )
            )
            let bezier = G.Bezier.cubic(
                from: center,
                control1: G.Point<2>(x: 1, y: 2),
                control2: G.Point<2>(x: 3, y: 2),
                to: G.Point<2>(x: 4, y: 0)
            )
            let path = G.Path(G.Rectangle(llx: 0, lly: 0, urx: 4, ury: 2), radius: 1)
            let segment = try #require(path.subpaths.first?.segments.first)
            Self.record("Array.init(arc:)", expected: 2) { Benchmark.consume([G.Bezier](arc: arc)) }
            Self.record("Array.init(subdividing:into:)", expected: 6) {
                Benchmark.consume([G.Point<2>](subdividing: bezier, into: 4 as Cardinal))
            }
            Self.record("Array.init(ellipticalArc:)", expected: 2) {
                Benchmark.consume([G.Bezier](ellipticalArc: elliptical))
            }
            Self.record("Array.init(segment:)", expected: 2) { Benchmark.consume([G.Bezier](segment: segment)) }
            Self.record("Array.init(path:)", expected: 11) { Benchmark.consume([[G.Bezier]](path: path)) }
        }
    }
#endif
