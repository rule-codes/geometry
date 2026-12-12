#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Geometry
    import Scale
    import Testing

    extension Allocations {
        @Test
        func `Geometry hypercube counted by hand`() {
            typealias GeometryB = Geometry<Swift.Double, Swift.Int>
            let center = GeometryB.Point<2>([1.0, 2.0])
            let half = Linear<Swift.Double, Swift.Int>.Magnitude(1.5)
            let square = GeometryB.Square(center: center, halfSide: half)
            let point = GeometryB.Point<2>([1.5, 2.5])
            let factor = Scale<1, Swift.Double>(2.0)
            let vector = GeometryB.Vector<2>([1.0, 1.0])
            let affine = GeometryB.Point<2>.cartesian
            Self.record("Geometry.Hypercube.init(center:halfSide:)", expected: 0) {
                Benchmark.consume(GeometryB.Square(center: center, halfSide: half))
            }
            Self.record("Geometry.Hypercube.init(halfSide:)", expected: 0) { Benchmark.consume(GeometryB.Square(halfSide: half)) }
            Self.record("Geometry.Hypercube.init(center:side:)", expected: 0) {
                Benchmark.consume(GeometryB.Square(center: center, side: half))
            }
            Self.record("Geometry.Hypercube.init(side:)", expected: 0) { Benchmark.consume(GeometryB.Square(side: half)) }
            Self.record("Geometry.Hypercube.unit", expected: 0) { Benchmark.consume(GeometryB.Square.unit) }
            Self.record("Geometry.Hypercube.side", expected: 0) { Benchmark.consume(square.side) }
            Self.record("Geometry.Hypercube.contains(_:)", expected: 0) { Benchmark.consume(square.contains(point)) }
            Self.record("Geometry.Hypercube.scaled(by:)", expected: 0) { Benchmark.consume(square.scaled(by: factor)) }
            Self.record("Geometry.Hypercube.translated(by:using:)", expected: 0) {
                Benchmark.consume(square.translated(by: vector, using: affine))
            }
            Self.record("Geometry.Hypercube.map(_:)", expected: 0) { Benchmark.consume(square.map { $0 * 2 }) }
        }
    }
#endif
