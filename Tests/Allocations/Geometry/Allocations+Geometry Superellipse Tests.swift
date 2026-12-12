#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Geometry
    import Testing

    extension Allocations {
        @Test
        func `Geometry superellipse counted by hand`() {
            typealias GeometryB = Geometry<Swift.Double, Swift.Int>
            typealias Shape = GeometryB.Superellipse
            let box = GeometryB.Rectangle(center: GeometryB.Point<2>([0.0, 0.0]), halfExtents: GeometryB.Size<2>([2.0, 1.0]))
            let shape = Shape(box, radius: 0.5, exponent: 4.0)
            Self.record("Geometry.Superellipse.init(_:radius:exponent:)", expected: 0) {
                Benchmark.consume(Shape(box, radius: 0.5, exponent: 4.0))
            }
            Self.record("Geometry.Superellipse.sample(_:_:)", expected: 0) { Benchmark.consume(shape.sample(0.5, 0.25)) }
            Self.record("Geometry.Superellipse.height(_:thickness:rim:exponent:)", expected: 0) {
                Benchmark.consume(Shape.height(0.2, thickness: 1.0, rim: 0.5, exponent: 4.0))
            }
            Self.record("Geometry.Superellipse.slope(_:thickness:rim:exponent:)", expected: 0) {
                Benchmark.consume(Shape.slope(0.2, thickness: 1.0, rim: 0.5, exponent: 4.0))
            }
            Self.record("Geometry.Superellipse.normal(slope:_:_:)", expected: 0) {
                Benchmark.consume(Shape.normal(slope: 0.3, 0.6, 0.8))
            }
        }
    }
#endif
