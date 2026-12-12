#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Geometry
    import Testing
    import Vector

    extension Allocations {
        @Test
        func `Geometry region counted by hand`() {
            typealias G = Geometry<Swift.Double, Swift.Int>
            typealias Sample = G.Region.Sample
            let rectangle = G.Rectangle(llx: .quantized(0), lly: .quantized(0), urx: .quantized(10), ury: .quantized(6))
            let path = G.Path(rectangle)
            let tolerance = G.Length.quantized(0.1)
            let region = G.Region.path(path)
            let capsule = G.Region.capsule(rectangle)
            let point = G.Point<2>([3, 2])
            let gradient = Vector<2, Swift.Double>(x: 1, y: 0)
            let sample = Sample(distance: 1, gradient: gradient)
            let other = Sample(distance: 1.5, gradient: Vector<2, Swift.Double>(x: 0, y: 1))
            Self.record("Geometry.Region.init(_:tolerance:)", expected: 6) {
                do { Benchmark.consume(try G.Region(path, tolerance: tolerance)) } catch {}
            }
            Self.record("Geometry.Region.capsule(_:)", expected: 0) { Benchmark.consume(G.Region.capsule(rectangle)) }
            Self.record("Geometry.Region.sample(at:)", expected: 0) { Benchmark.consume(region.sample(at: point)) }
            Self.record("Geometry.Region.distance(to:)", expected: 0) { Benchmark.consume(capsule.distance(to: point)) }
            Self.record("Geometry.Region.boundingBox", expected: 0) { Benchmark.consume(region.boundingBox) }
            Self.record("Geometry.Region.Sample.init(distance:gradient:)", expected: 0) {
                Benchmark.consume(Sample(distance: 2, gradient: gradient))
            }
            Self.record("Geometry.Region.Sample.joined(with:radius:)", expected: 0) {
                Benchmark.consume(sample.joined(with: other, radius: 1))
            }
            Self.record("Geometry.Region.Sample.ball(_:_:radius:)", expected: 0) {
                Benchmark.consume(Sample.ball(3, 4, radius: 2))
            }
            Self.record("Geometry.Region.Sample.corner(_:halves:_:)", expected: 0) {
                Benchmark.consume(Sample.corner(1, halves: 3, 2))
            }
            Self.record("Geometry.Region.Sample.exponent(_:)", expected: 0) { Benchmark.consume(Sample.exponent(4)) }
            Self.record("Geometry.Region.Sample.box(_:_:halfX:halfY:radius:exponent:)", expected: 0) {
                Benchmark.consume(Sample.box(4, 3, halfX: 3, halfY: 2, radius: 1, exponent: 4))
            }
            Self.record("Geometry.Region.Sample.polygon(_:_:side:edges:)", expected: 0) {
                Benchmark.consume(
                    Sample.polygon(1, 1, side: .inside) { visit in
                        visit(0, 0, 4, 0)
                        visit(4, 0, 4, 4)
                        visit(4, 4, 0, 0)
                    }
                )
            }
        }
    }
#endif
