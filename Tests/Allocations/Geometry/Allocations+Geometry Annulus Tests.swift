#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Foundation
    import Geometry
    import Testing

    extension Allocations {
        @Test
        func `Geometry annulus counted by hand`() throws {
            typealias GeometryB = Geometry<Swift.Double, Swift.Int>
            let center = GeometryB.Point<2>([1.0, 2.0])
            let inner = GeometryB.Radius(1.0)
            let outer = GeometryB.Radius(2.0)
            let point = GeometryB.Point<2>([2.5, 2.0])
            guard let annulus = GeometryB.Annulus(center: center, inner: inner, outer: outer) else { return }
            let encoder = JSONEncoder()
            let decoder = JSONDecoder()
            let data = try encoder.encode(annulus)
            Self.record("Geometry.Annulus.init(center:inner:outer:)", expected: 0) {
                Benchmark.consume(GeometryB.Annulus(center: center, inner: inner, outer: outer))
            }
            Self.record("Geometry.Annulus.init(center:radius:width:)", expected: 0) {
                Benchmark.consume(GeometryB.Annulus(center: center, radius: outer, width: inner))
            }
            Self.record("Geometry.Annulus.width", expected: 0) { Benchmark.consume(annulus.width) }
            Self.record("Geometry.Annulus.radius", expected: 0) { Benchmark.consume(annulus.radius) }
            Self.record("Geometry.Annulus.area", expected: 0) { Benchmark.consume(annulus.area) }
            Self.record("Geometry.Annulus.circle(_:)", expected: 0) {
                Benchmark.consume(annulus.circle(.inner))
                Benchmark.consume(annulus.circle(.outer))
            }
            Self.record("Geometry.Annulus.contains(_:)", expected: 0) { Benchmark.consume(annulus.contains(point)) }
            Self.record("Geometry.Annulus.encode(to:)", expected: 17) {
                do { Benchmark.consume(try encoder.encode(annulus)) } catch {}
            }
            Self.record("Geometry.Annulus.init(from:)", expected: 20) {
                do { Benchmark.consume(try decoder.decode(GeometryB.Annulus.self, from: data)) } catch {}
            }
        }
    }
#endif
