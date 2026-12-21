#if (os(macOS) || os(Linux)) && !DEBUG
    import Angle
    import Benchmark
    import Cardinal
    import Geometry
    import Scale
    import Testing

    extension Allocations {
        @Test
        func `Geometry radial counted by hand`() {
            typealias GeometryB = Geometry<Swift.Double, Swift.Int>
            let center = GeometryB.Point<2>([1.0, 2.0])
            let radius = GeometryB.Radius(2.0)
            let count: Cardinal = 6
            let angle: Angle.Radian.Value<Swift.Double> = 0.3
            let share = Scale<1, Swift.Double>(0.5)
            let round = GeometryB.Radial(radius: radius)
            let other = GeometryB.Radial(radius: GeometryB.Radius(3.0))
            guard let star = GeometryB.Star(points: 5, outer: radius, inner: GeometryB.Radius(1.0), at: center) else { return }
            Self.record("Geometry.Radial.init(_: (Angle.Radian.Value<Scalar>) -> Radius)", expected: 1) {
                Benchmark.consume(GeometryB.Radial { _ in radius })
            }
            Self.record("Geometry.Radial.init(_: Geometry.Star)", expected: 1) {
                Benchmark.consume(GeometryB.Radial(star))
            }
            Self.record("Geometry.Radial.init(radius:)", expected: 1) { Benchmark.consume(GeometryB.Radial(radius: radius)) }
            Self.record("Geometry.Radial.radius(at:)", expected: 0) { Benchmark.consume(round.radius(at: angle)) }
            Self.record("Geometry.Radial.mixed(to:at:)", expected: 1) { Benchmark.consume(round.mixed(to: other, at: share)) }
            Self.record("Geometry.Radial.rotated(by:)", expected: 1) { Benchmark.consume(round.rotated(by: angle)) }
            Self.record("Geometry.Radial.scaled(by:)", expected: 1) { Benchmark.consume(round.scaled(by: share)) }
            Self.record("Geometry.Radial.vertices(about:count:)", expected: 1) {
                Benchmark.consume(round.vertices(about: center, count: count))
            }
        }
    }
#endif
