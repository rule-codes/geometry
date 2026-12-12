#if (os(macOS) || os(Linux)) && !DEBUG
    import Angle
    import Benchmark
    import Cardinal
    import Foundation
    import Geometry
    import Testing

    extension Allocations {
        @Test
        func `Geometry star counted by hand`() throws {
            typealias GeometryB = Geometry<Swift.Double, Swift.Int>
            let center = GeometryB.Point<2>([1.0, 2.0])
            let points: Cardinal = 5
            let outer = GeometryB.Radius(2.0)
            let inner = GeometryB.Radius(1.0)
            let angle: Angle.Radian.Value<Swift.Double> = 0.3
            guard let star = GeometryB.Star(points: points, outer: outer, inner: inner, at: center) else { return }
            let encoder = JSONEncoder()
            let decoder = JSONDecoder()
            let data = try encoder.encode(star)
            Self.record("Geometry.Star.init(points:outer:inner:at:)", expected: 0) {
                Benchmark.consume(GeometryB.Star(points: points, outer: outer, inner: inner, at: center))
            }
            Self.record("Geometry.Star.init(points:outer:inner:)", expected: 0) {
                Benchmark.consume(GeometryB.Star(points: points, outer: outer, inner: inner))
            }
            Self.record("Geometry.Star.radius(at:)", expected: 0) { Benchmark.consume(star.radius(at: angle)) }
            Self.record("Geometry.Star.vertices", expected: 1) { Benchmark.consume(star.vertices) }
            Self.record("Geometry.Star.encode(to:)", expected: 17) {
                do { Benchmark.consume(try encoder.encode(star)) } catch {}
            }
            Self.record("Geometry.Star.init(from:)", expected: 21) {
                do { Benchmark.consume(try decoder.decode(GeometryB.Star.self, from: data)) } catch {}
            }
        }
    }
#endif
