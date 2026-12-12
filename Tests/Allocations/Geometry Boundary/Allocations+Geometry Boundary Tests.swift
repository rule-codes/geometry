#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Boundary
    import Geometry
    import Geometry_Boundary
    import Testing

    extension Allocations {
        @Test
        func `Geometry boundary corner counted by hand`() {
            typealias GeometryB = Geometry<Swift.Double, Swift.Int>
            let box = GeometryB.Rectangle(center: GeometryB.Point<2>([1.0, 2.0]), halfExtents: GeometryB.Size<2>([2.0, 3.0]))
            Self.record("Geometry.Orthotope.corner(_:)", expected: 0) {
                Benchmark.consume(box.corner(.topLeft))
                Benchmark.consume(box.corner(.bottomRight))
            }
        }
    }
#endif
