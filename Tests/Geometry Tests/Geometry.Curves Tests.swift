#if Affine
    import Direction
    import Displacement
    @testable import Geometry
    @testable import Affine
    @testable import Linear
    import Scale
    import Space
    import Testing
    import Vector

    private typealias Geo = Geometry<Double, Void>
    private typealias Length = Linear<Double, Void>.Magnitude
    private typealias Radians = Angle.Radian.Value<Double>

    private func near(_ a: Double, _ b: Double) -> Bool { abs(a - b) < 1e-9 }

    private func at(_ x: Double, _ y: Double) -> Geo.Point<2> { Geo.Point([x, y]) }

    private func arc(from start: Double, to end: Double) throws -> Geo.Arc {
        try #require(Geo.Arc(center: at(0, 0), radius: .init(1), start: Radians(_unchecked: start), end: Radians(_unchecked: end)))
    }

    private func ellipseArc(from start: Double, to end: Double) throws -> Geo.Ellipse.Arc {
        try #require(
            Geo.Ellipse.Arc(
                center: at(0, 0),
                semiaxes: .init(major: 2, minor: 1),
                orientation: Radians(_unchecked: 0),
                start: Radians(_unchecked: start),
                end: Radians(_unchecked: end)
            )
        )
    }

    private let pi = Double.pi

    @Suite struct `Geometry.Curves Tests` {

        @Test(
            arguments: [
                (0.0, pi / 2, pi / 4, true), (0.0, pi / 2, pi, false),
                (1.5 * pi, 2.5 * pi, 0.0, true), (1.5 * pi, 2.5 * pi, pi, false),
                (pi / 2, 0.0, pi / 4, true), (pi / 2, 0.0, pi, false),
                (pi / 4, -pi / 4, 0.0, true), (pi / 4, -pi / 4, pi, false),
            ] as [(Double, Double, Double, Bool)]
        )
        func `an arc holds the points of its sweep, in either direction and across zero`(
            start: Double,
            end: Double,
            angle: Double,
            holds: Bool
        ) throws {
            let curve = try arc(from: start, to: end)
            #expect(curve.contains(at(Double.cos(angle), Double.sin(angle))) == holds)
        }

        @Test(
            arguments: [
                (0.0, pi / 2, 0.0, 0.0, 1.0, 1.0),
                (1.75 * pi, 2.25 * pi, 0.5.squareRoot(), -0.5.squareRoot(), 1.0, 0.5.squareRoot()),
                (pi / 2, 0.0, 0.0, 0.0, 1.0, 1.0),
                (pi / 4, -pi / 4, 0.5.squareRoot(), -0.5.squareRoot(), 1.0, 0.5.squareRoot()),
            ] as [(Double, Double, Double, Double, Double, Double)]
        )
        func `the bounds of an arc reach the axis extremes it passes`(
            start: Double,
            end: Double,
            llx: Double,
            lly: Double,
            urx: Double,
            ury: Double
        ) throws {
            let box = Geo.bounds(of: try arc(from: start, to: end))
            #expect(near(box.llx.underlying, llx) && near(box.lly.underlying, lly))
            #expect(near(box.urx.underlying, urx) && near(box.ury.underlying, ury))
        }

        @Test(
            arguments: [
                (0.0, pi / 2, 0.0, 0.0, 2.0, 1.0),
                (-pi / 2, pi / 2, 0.0, -1.0, 2.0, 1.0),
                (pi / 2, -pi / 2, 0.0, -1.0, 2.0, 1.0),
                (1.5 * pi, 2.5 * pi, 0.0, -1.0, 2.0, 1.0),
                (pi / 2, 1.5 * pi, -2.0, -1.0, 0.0, 1.0),
                (1.5 * pi, pi / 2, -2.0, -1.0, 0.0, 1.0),
            ] as [(Double, Double, Double, Double, Double, Double)]
        )
        func `the bounds of an elliptical arc reach the axis extremes it passes`(
            start: Double,
            end: Double,
            llx: Double,
            lly: Double,
            urx: Double,
            ury: Double
        ) throws {
            let box = try ellipseArc(from: start, to: end).boundingBox
            #expect(near(box.llx.underlying, llx) && near(box.lly.underlying, lly))
            #expect(near(box.urx.underlying, urx) && near(box.ury.underlying, ury))
        }

        @Test(
            arguments: [
                (0.0, pi / 2, pi / 4, true), (0.0, pi / 2, pi, false),
                (1.5 * pi, 2.5 * pi, 0.0, true), (1.5 * pi, 2.5 * pi, pi, false),
                (pi / 2, 0.0, pi / 4, true), (pi / 2, 0.0, pi, false),
                (pi / 4, -pi / 4, 0.0, true), (pi / 4, -pi / 4, pi, false),
            ] as [(Double, Double, Double, Bool)]
        )
        func `an elliptical arc holds the points of its sweep, in either direction and across zero`(
            start: Double,
            end: Double,
            angle: Double,
            holds: Bool
        ) throws {
            let curve = try ellipseArc(from: start, to: end)
            #expect(curve.contains(at(2 * Double.cos(angle), Double.sin(angle))) == holds)
            #expect(!curve.contains(at(0, 0)))
        }

        @Test func `an elliptical arc reads its axes, turns and scales`() throws {
            let curve = try ellipseArc(from: 0, to: pi / 2)
            #expect(curve.semiaxis(.major).underlying == 2 && curve.semiaxis(.minor).underlying == 1)
            #expect(curve.ellipse.semiaxis(.major).underlying == 2)
            #expect(!curve.isFullEllipse)
            #expect(try ellipseArc(from: 0, to: 2 * pi).isFullEllipse)
            let tangent = curve.tangent(at: 0)
            #expect(near(tangent.dx.underlying, 0) && near(tangent.dy.underlying, 1))
            let moved = curve.translated(by: .init(dx: 1, dy: 2), using: Geo.Point<2>.cartesian)
            #expect(moved.center == at(1, 2))
            #expect(try #require(curve.scaled(by: 2)).semiaxis(.major).underlying == 4)
            #expect(curve.scaled(by: -1) == nil)
        }

        @Test func `a bezier is evaluated, differentiated, scaled and subdivided`() {
            let line = Geo.Bezier.linear(from: at(0, 0), to: at(2, 4))
            #expect(Geo.point(of: line, at: 0.5) == at(1, 2))
            #expect(Geo.derivative(of: line, at: 0.5) == Geo.Vector(dx: 2, dy: 4))
            #expect(line.scaled(by: 2).point(at: 1) == at(4, 8))
            let points = [Geo.Point<2>](subdividing: line, into: 2)
            #expect(points == [at(0, 0), at(1, 2), at(2, 4)])
        }

        @Test func `a ray is followed, measured and intersected`() throws {
            let ray = try Geo.Ray(from: at(0, 0), through: at(1, 0))
            #expect(Geo.point(of: ray, at: 3) == at(3, 0))
            #expect(Geo.contains(ray, point: at(2, 0)))
            #expect(!Geo.contains(ray, point: at(-2, 0)))
            #expect(Geo.distance(from: ray, to: at(2, 5)).underlying == 5)
            #expect(Geo.distance(from: ray, to: at(-3, 4)).underlying == 5)
            #expect(ray.closest(to: at(-3, 4)) == at(0, 0))
            let up = try Geo.Ray(from: at(2, -1), through: at(2, 0))
            #expect(ray.intersection(with: up) == at(2, 0))
            #expect(up.intersection(with: ray) == at(2, 0))
            let away = try Geo.Ray(from: at(2, 1), through: at(2, 2))
            #expect(ray.intersection(with: away) == nil)
            #expect(ray.intersection(with: ray) == nil)
            let square = Geo.Ngon<4>(a: at(1, -1), b: at(2, -1), c: at(2, 1), d: at(1, 1))
            #expect(ray.intersections(with: square).count == 2)
        }

        @Test func `a line meets the edges of a polygon between their ends`() throws {
            let line = try Geo.Line(from: at(0, 0), to: at(1, 0))
            let square = Geo.Ngon<4>(a: at(1, -1), b: at(2, -1), c: at(2, 1), d: at(1, 1))
            #expect(line.intersections(with: square) == [at(2, 0), at(1, 0)])
            let above = try Geo.Line(from: at(0, 5), to: at(1, 5))
            #expect(above.intersections(with: square).isEmpty)
            let segment = Geo.LineSegment(start: at(0, 0), end: at(3, 0))
            #expect(Geo.intersections(of: segment, with: square) == [at(2, 0), at(1, 0)])
        }
    }
#endif
