#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Displacement
    import Finite
    import Foundation
    import Geometry
    import Matrix
    import Scale
    import Tagged
    import Testing

    extension Allocations {
        @Test
        func `Geometry point made by hand`() {
            typealias GeometryB = Geometry<Swift.Double, Swift.Int>
            let x = GeometryB.X(1.0)
            let y = GeometryB.Y(2.0)
            let z = GeometryB.Z(3.0)
            let point = GeometryB.Point<2>(x: x, y: y)
            let integral = Geometry<Swift.Int, Swift.Int>.Point<2>([1, 2])
            let position = point.position
            Self.record("Geometry.Point.init(_: InlineArray<N, Scalar>)", expected: 0) {
                Benchmark.consume(GeometryB.Point<2>([1.0, 2.0]))
            }
            Self.record("Geometry.Point.init(_: Tagged<Space, Point::Point<N, Scalar>>)", expected: 0) {
                Benchmark.consume(GeometryB.Point<2>(position))
            }
            Self.record("Geometry.Point.init(_:_:)", expected: 0) {
                Benchmark.consume(GeometryB.Point<2>(integral) { Swift.Double($0) })
            }
            Self.record("Geometry.Point.init(planar:)", expected: 0) { Benchmark.consume(GeometryB.Point<2>(planar: point)) }
            Self.record("Geometry.Point.init(x:)", expected: 0) { Benchmark.consume(GeometryB.Point<1>(x: x)) }
            Self.record("Geometry.Point.init(x:y:)", expected: 0) { Benchmark.consume(GeometryB.Point<2>(x: x, y: y)) }
            Self.record("Geometry.Point.init(x:y:z:)", expected: 0) { Benchmark.consume(GeometryB.Point<3>(x: x, y: y, z: z)) }
            Self.record("Geometry.Point.zero", expected: 0) { Benchmark.consume(GeometryB.Point<2>.zero) }
        }

        @Test
        func `Geometry point read by hand`() throws {
            typealias GeometryB = Geometry<Swift.Double, Swift.Int>
            let point = GeometryB.Point<2>([1.0, 2.0])
            let other = GeometryB.Point<2>([4.0, 6.0])
            let index: Finite.Ordinal<2> = 1
            let share = Scale<1, Swift.Double>(0.5)
            let encoder = JSONEncoder()
            let decoder = JSONDecoder()
            let data = try encoder.encode(point)
            Self.record("Geometry.Point.coordinates", expected: 0) { Benchmark.consume(point.coordinates) }
            Self.record("Geometry.Point.subscript(_:)", expected: 0) { Benchmark.consume(point[index]) }
            Self.record("Geometry.Point.distance(to:)", expected: 0) { Benchmark.consume(point.distance(to: other)) }
            Self.record("Geometry.Point.lerp(to:t:)", expected: 0) { Benchmark.consume(point.lerp(to: other, t: share)) }
            Self.record("Geometry.Point.map(_:)", expected: 0) { Benchmark.consume(point.map { $0 * 2 }) }
            Self.record("Geometry.Point.encode(to:)", expected: 10) {
                do { Benchmark.consume(try encoder.encode(point)) } catch {}
            }
            Self.record("Geometry.Point.init(from:)", expected: 14) {
                do { Benchmark.consume(try decoder.decode(GeometryB.Point<2>.self, from: data)) } catch {}
            }
        }

        @Test
        func `Geometry point moved by hand`() {
            typealias GeometryB = Geometry<Swift.Double, Swift.Int>
            let point = GeometryB.Point<2>([1.0, 2.0])
            let map = Matrix<2, 3, Swift.Double>.identity
            let offset = Displacement<2, Swift.Double>(dx: 1.0, dy: 2.0)
            let affine = GeometryB.Point<2>.cartesian
            Self.record("Geometry.Point.cartesian", expected: 0) { Benchmark.consume(GeometryB.Point<2>.cartesian) }
            Self.record("Geometry.Point.transformed(by:)", expected: 0) { Benchmark.consume(point.transformed(by: map)) }
            Self.record("Geometry.Point.transformed(by:to:)", expected: 0) {
                Benchmark.consume(point.transformed(by: map, to: Swift.UInt.self))
            }
            Self.record("Geometry.Point.translated(by:using:)", expected: 0) {
                Benchmark.consume(point.translated(by: offset, using: affine))
            }
        }
    }
#endif
