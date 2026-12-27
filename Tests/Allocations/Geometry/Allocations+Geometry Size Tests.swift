#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Finite
    import Foundation
    import Geometry
    import Testing

    extension Allocations {
        @Test
        func `Geometry B depth and magnitude counted by hand`() {
            typealias GeometryB = Geometry<Swift.Double, Swift.Int>
            let depth = GeometryB.Depth(1.5)
            let stride: Swift.Double = 0.5
            let linear = Linear<Swift.Double, Swift.Int>.Magnitude(2.5)
            Self.record("Geometry.Depth.init(floatLiteral:)", expected: 0) {
                Benchmark.consume(GeometryB.Depth(floatLiteral: 1.5))
            }
            Self.record("Geometry.Depth.advanced(by:)", expected: 0) { Benchmark.consume(depth.advanced(by: stride)) }
            Self.record("Geometry.Magnitude.init(_:)", expected: 0) { Benchmark.consume(GeometryB.Magnitude(linear)) }
            Self.record("Geometry.Magnitude.init(floatLiteral:)", expected: 0) {
                Benchmark.consume(GeometryB.Magnitude(floatLiteral: 2.5))
            }
        }

        @Test
        func `Geometry B size counted by hand`() throws {
            typealias GeometryB = Geometry<Swift.Double, Swift.Int>
            let size = GeometryB.Size<2>([3.0, 4.0])
            let other = GeometryB.Size<2>([3.0, 5.0])
            let integral = Geometry<Swift.Int, Swift.Int>.Size<2>([3, 4])
            let width = GeometryB.Width(3.0)
            let height = GeometryB.Height(4.0)
            let scalar: Swift.Double = 2.0
            let index: Finite.Ordinal<2> = 1
            let encoder = JSONEncoder()
            let decoder = JSONDecoder()
            let data = try encoder.encode(size)
            Self.record("Geometry.Size.init(_: InlineArray<N, Scalar>)", expected: 0) {
                Benchmark.consume(GeometryB.Size<2>([scalar, scalar]))
                Benchmark.consume(GeometryB.Size<1>(scalar))
            }
            Self.record("Geometry.Size.init(_:_:)", expected: 0) {
                Benchmark.consume(GeometryB.Size<2>(integral) { Swift.Double($0) })
            }
            Self.record("Geometry.Size.==(_:_:)", expected: 0) { Benchmark.consume(size == other) }
            Self.record("Geometry.Size.hash(into:)", expected: 0) {
                var hasher = Hasher()
                size.hash(into: &hasher)
                Benchmark.consume(hasher.finalize())
            }
            Self.record("Geometry.Size.init(from:)", expected: 14) {
                do { Benchmark.consume(try decoder.decode(GeometryB.Size<2>.self, from: data)) } catch {}
            }
            Self.record("Geometry.Size.encode(to:)", expected: 10) {
                do { Benchmark.consume(try encoder.encode(size)) } catch {}
            }
            Self.record("Geometry.Size.dimensions", expected: 0) { Benchmark.consume(size.dimensions) }
            Self.record("Geometry.Size.subscript(_:)", expected: 0) { Benchmark.consume(size[index]) }
            Self.record("Geometry.Size.map(_:)", expected: 0) { Benchmark.consume(size.map { $0 * 2 }) }
            Self.record("Geometry.Size.zero", expected: 0) { Benchmark.consume(GeometryB.Size<3>.zero) }
            Self.record("Geometry.Size.init(width:height:)", expected: 0) {
                Benchmark.consume(GeometryB.Size<2>(width: width, height: height))
            }
            Self.record("Geometry.Size.init(width:height:depth:)", expected: 0) {
                Benchmark.consume(GeometryB.Size<3>(width: width, height: height, depth: scalar))
            }
            Self.record("Geometry.Size.init(_:depth:)", expected: 0) {
                Benchmark.consume(GeometryB.Size<3>(size, depth: scalar))
            }
            Self.record("Geometry.Size.zip(_:_:_:)", expected: 0) {
                Benchmark.consume(GeometryB.Size<2>.zip(size, other) { $0 + $1 })
            }
            Self.record("Geometry.Size.init(floatLiteral:)", expected: 0) {
                Benchmark.consume(GeometryB.Size<1>(floatLiteral: 2.5))
            }
        }
    }
#endif
