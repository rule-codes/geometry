#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Foundation
    import Geometry
    import Ordinal
    import Scale
    import Testing

    extension Allocations {
        @Test
        func `Geometry ngon made by hand`() throws {
            typealias GeometryB = Geometry<Swift.Double, Swift.Int>
            let a = GeometryB.Point<2>([0.0, 0.0])
            let b = GeometryB.Point<2>([4.0, 0.0])
            let c = GeometryB.Point<2>([4.0, 3.0])
            let d = GeometryB.Point<2>([0.0, 3.0])
            let quad = GeometryB.Quadrilateral(a: a, b: b, c: c, d: d)
            let vertices = quad.vertices
            let array = [a, b, c, d]
            let integral = Geometry<Swift.Int, Swift.Int>.Quadrilateral([
                Geometry<Swift.Int, Swift.Int>.Point<2>([0, 0]), Geometry<Swift.Int, Swift.Int>.Point<2>([4, 0]),
                Geometry<Swift.Int, Swift.Int>.Point<2>([4, 3]), Geometry<Swift.Int, Swift.Int>.Point<2>([0, 3]),
            ])
            let encoder = JSONEncoder()
            let decoder = JSONDecoder()
            let data = try encoder.encode(quad)
            Self.record("Geometry.Ngon.init(_:)", expected: 0) { Benchmark.consume(GeometryB.Quadrilateral(vertices)) }
            Self.record("Geometry.Ngon.init(_:_:)", expected: 0) {
                Benchmark.consume(GeometryB.Quadrilateral(integral) { Swift.Double($0) })
            }
            Self.record("Geometry.Ngon.init(a:b:c:)", expected: 0) { Benchmark.consume(GeometryB.Triangle(a: a, b: b, c: c)) }
            Self.record("Geometry.Ngon.init(a:b:c:d:)", expected: 0) {
                Benchmark.consume(GeometryB.Quadrilateral(a: a, b: b, c: c, d: d))
            }
            Self.record("Geometry.Ngon.init(vertices:)", expected: 0) {
                Benchmark.consume(GeometryB.Quadrilateral(vertices: array))
            }
            Self.record("Geometry.Ngon.regular(sideLength: Scalar, at: Geometry.Point<2>)", expected: 0) {
                Benchmark.consume(GeometryB.Hexagon.regular(sideLength: 1.0, at: a))
            }
            Self.record("Geometry.Ngon.regular(circumradius: Scalar, at: Geometry.Point<2>)", expected: 0) {
                Benchmark.consume(GeometryB.Hexagon.regular(circumradius: 1.0, at: a))
            }
            Self.record("Geometry.Ngon.regular(inradius: Scalar, at: Geometry.Point<2>)", expected: 0) {
                Benchmark.consume(GeometryB.Hexagon.regular(inradius: 1.0, at: a))
            }
            Self.record("Geometry.Ngon.encode(to:)", expected: 35) {
                do { Benchmark.consume(try encoder.encode(quad)) } catch {}
            }
            Self.record("Geometry.Ngon.init(from:)", expected: 40) {
                do { Benchmark.consume(try decoder.decode(GeometryB.Quadrilateral.self, from: data)) } catch {}
            }
        }

        @Test
        func `Geometry ngon read by hand`() {
            typealias GeometryB = Geometry<Swift.Double, Swift.Int>
            let a = GeometryB.Point<2>([0.0, 0.0])
            let b = GeometryB.Point<2>([4.0, 0.0])
            let c = GeometryB.Point<2>([4.0, 3.0])
            let d = GeometryB.Point<2>([0.0, 3.0])
            let quad = GeometryB.Quadrilateral(a: a, b: b, c: c, d: d)
            let other = GeometryB.Quadrilateral(a: a, b: b, c: c, d: d)
            let triangle = GeometryB.Triangle(a: a, b: b, c: c)
            let index: Ordinal = 1
            Self.record("Geometry.Ngon.==(_:_:)", expected: 0) { Benchmark.consume(quad == other) }
            Self.record("Geometry.Ngon.hash(into:)", expected: 0) {
                var hasher = Hasher()
                quad.hash(into: &hasher)
                Benchmark.consume(hasher.finalize())
            }
            Self.record("Geometry.Ngon.subscript(_:)", expected: 0) { Benchmark.consume(quad[index]) }
            Self.record("Geometry.Ngon.a", expected: 0) {
                Benchmark.consume(quad.a)
                Benchmark.consume(triangle.a)
            }
            Self.record("Geometry.Ngon.b", expected: 0) {
                Benchmark.consume(quad.b)
                Benchmark.consume(triangle.b)
            }
            Self.record("Geometry.Ngon.c", expected: 0) {
                Benchmark.consume(quad.c)
                Benchmark.consume(triangle.c)
            }
            Self.record("Geometry.Ngon.d", expected: 0) { Benchmark.consume(quad.d) }
            Self.record("Geometry.Ngon.vertexArray", expected: 1) { Benchmark.consume(quad.vertexArray) }
            Self.record("Geometry.Ngon.edges", expected: 0) { Benchmark.consume(quad.edges) }
            Self.record("Geometry.Ngon.diagonals", expected: 0) { Benchmark.consume(quad.diagonals) }
            Self.record("Geometry.Ngon.triangles", expected: 0) { Benchmark.consume(quad.triangles) }
            Self.record("Geometry.Ngon.polygon", expected: 1) { Benchmark.consume(quad.polygon) }
            Self.record("Geometry.Ngon.map(_:)", expected: 0) { Benchmark.consume(quad.map { $0 * 2 }) }
        }

        @Test
        func `Geometry ngon measured by hand`() {
            typealias GeometryB = Geometry<Swift.Double, Swift.Int>
            let a = GeometryB.Point<2>([0.0, 0.0])
            let b = GeometryB.Point<2>([4.0, 0.0])
            let c = GeometryB.Point<2>([4.0, 3.0])
            let d = GeometryB.Point<2>([0.0, 3.0])
            let quad = GeometryB.Quadrilateral(a: a, b: b, c: c, d: d)
            let triangle = GeometryB.Triangle(a: a, b: b, c: c)
            let inside = GeometryB.Point<2>([3.0, 1.0])
            Self.record("Geometry.area(of: Ngon<N>)", expected: 0) { Benchmark.consume(GeometryB.area(of: quad)) }
            Self.record("Geometry.shoelace(of: Ngon<N>)", expected: 0) { Benchmark.consume(GeometryB.shoelace(of: quad)) }
            Self.record("Geometry.perimeter(of: Ngon<N>)", expected: 0) { Benchmark.consume(GeometryB.perimeter(of: quad)) }
            Self.record("Geometry.centroid(of: Ngon<N>)", expected: 0) { Benchmark.consume(GeometryB.centroid(of: quad)) }
            Self.record("Geometry.Ngon.shoelace", expected: 0) { Benchmark.consume(quad.shoelace) }
            Self.record("Geometry.Ngon.signedArea", expected: 0) { Benchmark.consume(quad.signedArea) }
            Self.record("Geometry.Ngon.area", expected: 0) { Benchmark.consume(quad.area) }
            Self.record("Geometry.Ngon.perimeter", expected: 0) { Benchmark.consume(quad.perimeter) }
            Self.record("Geometry.Ngon.centroid", expected: 0) {
                Benchmark.consume(quad.centroid)
                Benchmark.consume(triangle.centroid)
            }
            Self.record("Geometry.Ngon.boundingBox", expected: 0) { Benchmark.consume(quad.boundingBox) }
            Self.record("Geometry.Ngon.isConvex", expected: 0) { Benchmark.consume(quad.isConvex) }
            Self.record("Geometry.Ngon.isCounterClockwise", expected: 0) { Benchmark.consume(quad.isCounterClockwise) }
            Self.record("Geometry.Ngon.isClockwise", expected: 0) { Benchmark.consume(quad.isClockwise) }
            Self.record("Geometry.Ngon.reversed", expected: 0) { Benchmark.consume(quad.reversed) }
            Self.record("Geometry.Ngon.contains(_:)", expected: 0) { Benchmark.consume(quad.contains(inside)) }
            Self.record("Geometry.Ngon.contains(_:boundary:)", expected: 0) {
                Benchmark.consume(triangle.contains(inside, boundary: .included))
            }
        }

        @Test
        func `Geometry triangle counted by hand`() {
            typealias GeometryB = Geometry<Swift.Double, Swift.Int>
            let a = GeometryB.Point<2>([0.0, 0.0])
            let b = GeometryB.Point<2>([4.0, 0.0])
            let c = GeometryB.Point<2>([4.0, 3.0])
            let d = GeometryB.Point<2>([0.0, 3.0])
            let quad = GeometryB.Quadrilateral(a: a, b: b, c: c, d: d)
            let triangle = GeometryB.Triangle(a: a, b: b, c: c)
            let inside = GeometryB.Point<2>([3.0, 1.0])
            let factor = Scale<1, Swift.Double>(2.0)
            let vector = GeometryB.Vector<2>([1.0, 1.0])
            let affine = GeometryB.Point<2>.cartesian
            Self.record("Geometry.Ngon.sideLengths", expected: 0) { Benchmark.consume(triangle.sideLengths) }
            Self.record("Geometry.Ngon.incircle", expected: 0) { Benchmark.consume(triangle.incircle) }
            Self.record("Geometry.Ngon.circumcircle", expected: 0) { Benchmark.consume(triangle.circumcircle) }
            Self.record("Geometry.Ngon.orthocenter", expected: 0) { Benchmark.consume(triangle.orthocenter) }
            Self.record("Geometry.Ngon.angles", expected: 0) { Benchmark.consume(triangle.angles) }
            Self.record("Geometry.Ngon.barycentric(_:)", expected: 0) { Benchmark.consume(triangle.barycentric(inside)) }
            Self.record("Geometry.Ngon.point(u:v:w:)", expected: 0) {
                Benchmark.consume(triangle.point(u: 0.2, v: 0.3, w: 0.5))
            }
            Self.record("Geometry.Ngon.scaled(by: Scale<1, Scalar>)", expected: 0) {
                Benchmark.consume(quad.scaled(by: factor))
                Benchmark.consume(triangle.scaled(by: factor))
            }
            Self.record("Geometry.Ngon.scaled(by:about:)", expected: 0) {
                Benchmark.consume(quad.scaled(by: factor, about: inside))
            }
            Self.record("Geometry.Ngon.translated(by:using:)", expected: 0) {
                Benchmark.consume(quad.translated(by: vector, using: affine))
            }
        }
    }
#endif
