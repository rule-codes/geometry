#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Geometry
    import Ordinal
    import Testing

    extension Allocations {
        @Test
        func `Geometry edges counted by hand`() {
            typealias GeometryB = Geometry<Swift.Double, Swift.Int>
            let a = GeometryB.Point<2>([0.0, 0.0])
            let b = GeometryB.Point<2>([1.0, 0.0])
            let c = GeometryB.Point<2>([1.0, 1.0])
            let d = GeometryB.Point<2>([0.0, 1.0])
            let triangle = GeometryB.Triangle(a: a, b: b, c: c).edges
            let quad = GeometryB.Quadrilateral(a: a, b: b, c: c, d: d).edges
            let other = GeometryB.Quadrilateral(a: a, b: b, c: c, d: d).edges
            let segments = quad.segments
            let index: Ordinal = 1
            Self.record("Geometry.Edges.init(_:)", expected: 0) { Benchmark.consume(GeometryB.Edges<4>(segments)) }
            Self.record("Geometry.Edges.==(_:_:)", expected: 0) { Benchmark.consume(quad == other) }
            Self.record("Geometry.Edges.hash(into:)", expected: 0) {
                var hasher = Hasher()
                quad.hash(into: &hasher)
                Benchmark.consume(hasher.finalize())
            }
            Self.record("Geometry.Edges.subscript(_:)", expected: 0) { Benchmark.consume(quad[index]) }
            Self.record("Geometry.Edges.ab", expected: 0) {
                Benchmark.consume(triangle.ab)
                Benchmark.consume(quad.ab)
            }
            Self.record("Geometry.Edges.bc", expected: 0) {
                Benchmark.consume(triangle.bc)
                Benchmark.consume(quad.bc)
            }
            Self.record("Geometry.Edges.ca", expected: 0) { Benchmark.consume(triangle.ca) }
            Self.record("Geometry.Edges.cd", expected: 0) { Benchmark.consume(quad.cd) }
            Self.record("Geometry.Edges.da", expected: 0) { Benchmark.consume(quad.da) }
        }
    }
#endif
