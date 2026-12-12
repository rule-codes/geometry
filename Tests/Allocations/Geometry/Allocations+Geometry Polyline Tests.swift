#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Geometry
    import Testing
    import Vector

    extension Allocations {
        @Test
        func `Geometry polyline counted by hand`() {
            typealias G = Geometry<Swift.Double, Swift.Int>
            typealias Line = G.Polyline
            let first = G.Point<2>([0, 0])
            let rest: [G.Point<2>] = [G.Point<2>([4, 0]), G.Point<2>([4, 4])]
            let points: [G.Point<2>] = [first] + rest
            let vector = Vector<2, Swift.Double>(x: 3, y: 4)
            Self.record("Geometry.Polyline.catmullRom(_:closure:step:)", expected: 1) {
                Benchmark.consume(Line.catmullRom(points, closure: .open, step: 2))
            }
            Self.record("Geometry.Polyline.subdivided(_:closure:step:)", expected: 1) {
                Benchmark.consume(Line.subdivided(points, closure: .closed, step: 2))
            }
            Self.record("Geometry.Polyline.normal(of:)", expected: 0) { Benchmark.consume(Line.normal(of: vector)) }
            Self.record("Geometry.Polyline.unit(of:)", expected: 0) { Benchmark.consume(Line.unit(of: vector)) }
            Self.record("Geometry.Polyline.normals(of:)", expected: 1) { Benchmark.consume(Line.normals(of: points)) }
            Self.record("Geometry.Polyline.lengths(of:)", expected: 1) { Benchmark.consume(Line.lengths(of: points)) }
            Self.record("Geometry.Polyline.point(at:along:)", expected: 0) {
                Benchmark.consume(Line.point(at: 5, along: points))
            }
            Self.record("Geometry.Polyline.point(atShare:along:)", expected: 0) {
                Benchmark.consume(Line.point(atShare: 0.5, along: points))
            }
            Self.record("Geometry.Polyline.point(at:from:through:)", expected: 0) {
                Benchmark.consume(Line.point(at: 5, from: first, through: rest))
            }
            Self.record("Geometry.Polyline.point(atShare:from:through:)", expected: 1) {
                Benchmark.consume(Line.point(atShare: 0.5, from: first, through: rest))
            }
            Self.record("Geometry.Polyline.prefix(_:length:)", expected: 1) {
                Benchmark.consume(Line.prefix(points, length: 5))
            }
            Self.record("Geometry.Polyline.ribbon(_:halfWidth:)", expected: 1) {
                Benchmark.consume(Line.ribbon(points) { _, _ in 1 })
            }
        }
    }
#endif
