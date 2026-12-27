#if Affine
    import Angle
    import Cardinal
    import Direction
    import Geometry
    import Linear
    import Rotation
    import Scale
    import Testing
    import Vector

    private typealias Plane = Geometry<Double, Void>
    private typealias Radians = Angle.Radian.Value<Double>

    private func at(_ x: Double, _ y: Double) -> Plane.Point<2> { Plane.Point<2>([x, y]) }

    private func circle(_ x: Double, _ y: Double, _ radius: Double) throws -> Plane.Circle {
        try Plane.Circle(center: at(x, y), radius: Plane.Radius(radius))
    }

    private func isNear(_ one: Double, _ two: Double) -> Bool { abs(one - two) < 1e-9 }

    private func isNear(_ one: Plane.Point<2>, _ x: Double, _ y: Double) -> Bool { isNear(one[0], x) && isNear(one[1], y) }

    @Suite
    struct `Geometry.Degenerate Tests` {

        @Test
        func `each direction has the unit vector of its axis`() {
            let vectors = [Plane.Direction.right, .up, .left, .down].map(\.unitVector)
            #expect(vectors.map(\.dx.underlying) == [1, 0, -1, 0])
            #expect(vectors.map(\.dy.underlying) == [0, 1, 0, -1])
        }

        @Test
        func `a clockwise arc has its tangent along the way it runs`() throws {
            let arc = try #require(Plane.Arc(center: at(0, 0), radius: 1, start: .zero, end: Radians(_unchecked: -.pi)))
            #expect(isNear(arc.tangent(at: 0).dx.underlying, 0))
            #expect(isNear(arc.tangent(at: 0).dy.underlying, -1))
            let elliptical = Plane.Ellipse.Arc(arc)
            #expect(isNear(elliptical.tangent(at: 0).dx.underlying, 0))
            #expect(isNear(elliptical.tangent(at: 0).dy.underlying, -1))
        }

        @Test
        func `a circle or an arc is not scaled by a negative factor`() throws {
            let circle = try circle(1, 2, 3)
            #expect(circle.scaled(by: -1) == nil)
            #expect(circle.scaled(by: -1, about: at(0, 0)) == nil)
            #expect(circle.scaled(by: 0)?.radius.value == 0)
            let arc = try #require(Plane.Arc.circle(center: at(0, 0), radius: 1))
            #expect(arc.scaled(by: -1) == nil)
            #expect(Plane.Ellipse.Arc(arc).scaled(by: -1) == nil)
        }

        @Test
        func `two circles meet the same way in either order`() throws {
            let (small, large) = (try circle(0, 0, 1), try circle(3, 0, 3))
            #expect(small.intersects(large))
            #expect(large.intersects(small))
            let forward = small.intersection(with: large)
            let backward = large.intersection(with: small)
            #expect(forward.count == 2)
            #expect(backward.count == 2)
            for point in forward + backward {
                #expect(isNear(point.distance(to: small.center).underlying, 1))
                #expect(isNear(point.distance(to: large.center).underlying, 3))
            }
            #expect(!(try circle(3.5, 0, 1).intersects(large)))
            #expect(try circle(3.5, 0, 1).intersection(with: large) == [])
        }

        @Test
        func `two circles that touch meet in one point, also where the numbers round past it`() throws {
            let points = try circle(0, 0, 5.2).intersection(with: circle(1, 0, 4.2))
            #expect(points.count == 1)
            #expect(points.allSatisfy { isNear($0, 5.2, 0) })
            #expect(try circle(0, 0, 1e200).intersection(with: circle(1, 0, 1e200)) == [])
        }

        @Test
        func `a triangle without extent has no circle in it or around it`() throws {
            let point = Plane.Triangle(a: at(1, 1), b: at(1, 1), c: at(1, 1))
            #expect(Plane.Circle.incircle(of: point) == nil)
            #expect(Plane.Circle.circumcircle(of: point) == nil)
            let huge = Plane.Triangle(a: at(0, 0), b: at(1e200, 0), c: at(0, 1e200))
            #expect(Plane.Circle.incircle(of: huge) == nil)
            let around = try #require(Plane.Circle.circumcircle(of: huge))
            #expect(around.center == at(5e199, 5e199))
            #expect(isNear(around.radius.value / 1e200, 0.5.squareRoot()))
        }

        @Test
        func `a curve that stays in one point has no tangent and no normal`() {
            let point = Plane.Bezier(point: at(2, 3))
            #expect(point.derivative(at: 0.5) == nil)
            #expect(point.tangent(at: 0.5) == nil)
            #expect(point.normal(at: 0.5) == nil)
            let still = Plane.Bezier.linear(from: at(2, 3), to: at(2, 3))
            #expect(still.derivative(at: 0.5) == .zero)
            #expect(still.tangent(at: 0.5) == nil)
            #expect(still.normal(at: 0.5) == nil)
        }

        @Test
        func `the derivative of a cubic is three times the curve of its differences`() throws {
            let curve = Plane.Bezier.cubic(from: at(0, 0), control1: at(1, 2), control2: at(3, 3), to: at(4, 0))
            let start = try #require(curve.derivative(at: 0))
            #expect(start.dx.underlying == 3)
            #expect(start.dy.underlying == 6)
            let middle = try #require(curve.derivative(at: 0.5))
            #expect(middle.dx.underlying == 4.5)
            #expect(middle.dy.underlying == 0.75)
        }

        @Test
        func `a curve in no pieces has no points and no length, and in one piece its ends`() {
            let line = Plane.Bezier.linear(from: at(0, 0), to: at(3, 4))
            #expect(line.subdivide(into: 0).isEmpty)
            #expect(line.length(segments: 0) == 0)
            #expect(line.subdivide(into: 1) == [at(0, 0), at(3, 4)])
            #expect(line.length(segments: 1) == 5)
        }

        @Test
        func `an ellipse is not turned by an angle that is not finite`() {
            #expect(Plane.Ellipse(center: at(0, 0), semiaxes: .init(major: 2, minor: 1), orientation: Radians(_unchecked: .infinity)) == nil)
            #expect(Plane.Ellipse.orientation(Radians(_unchecked: .nan)) == nil)
            let arc = Plane.Ellipse.Arc(
                center: at(0, 0),
                semiaxes: .init(major: 2, minor: 1),
                orientation: Radians(_unchecked: .infinity),
                start: .zero,
                end: .pi.half
            )
            #expect(arc == nil)
        }

        @Test
        func `the bounds of an arc hold the bottom of its circle and of its ellipse`() throws {
            let arc = try #require(
                Plane.Arc(center: at(0, 0), radius: 2, start: Radians(_unchecked: 1.25 * .pi), end: Radians(_unchecked: 1.75 * .pi))
            )
            let bounds = Plane.bounds(of: arc)
            #expect(isNear(bounds.lly.underlying, -2))
            #expect(isNear(bounds.ury.underlying, -2.0.squareRoot()))
            #expect(isNear(bounds.llx.underlying, -2.0.squareRoot()))
            #expect(isNear(bounds.urx.underlying, 2.0.squareRoot()))
        }

        @Test
        func `a whole elliptical arc has the bounds of its ellipse, and no length in no pieces`() throws {
            let arc = try #require(
                Plane.Ellipse.Arc(
                    center: at(1, 1),
                    semiaxes: .init(major: 3, minor: 2),
                    orientation: .zero,
                    start: .zero,
                    end: .pi.two
                )
            )
            #expect(arc.boundingBox == arc.ellipse.boundingBox)
            #expect(isNear(arc.boundingBox.llx.underlying, -2))
            #expect(arc.length(segments: 0) == 0)
            #expect(isNear(arc.length(segments: 1).underlying, 0))
        }

        @Test
        func `an arc between two points runs the way that is asked`() throws {
            for direction in [Direction.positive, .negative] {
                for extent in [Plane.Ellipse.Arc.Extent.minor, .major] {
                    let arc = try #require(
                        Plane.Ellipse.Arc(
                            from: at(1, 0),
                            to: at(0, 1),
                            rx: 1,
                            ry: 1,
                            xAxisOrientation: .zero,
                            extent: extent,
                            direction: direction
                        )
                    )
                    let turn = extent == .minor ? Double.pi / 2 : 1.5 * .pi
                    #expect(isNear(arc.sweep.underlying, direction == .positive ? turn : -turn))
                    #expect(isNear(arc.point(at: 0), 1, 0))
                    #expect(isNear(arc.point(at: 1), 0, 1))
                }
            }
        }

        @Test
        func `an arc between two points needs radii that are finite`() {
            let arc = Plane.Ellipse.Arc(
                from: at(1, 0),
                to: at(0, 1),
                rx: Plane.Length(.infinity),
                ry: 1,
                xAxisOrientation: .zero,
                extent: .minor,
                direction: .positive
            )
            #expect(arc == nil)
        }

        @Test
        func `an arc flattened more finely than its numbers allow stops at 65536 pieces`() throws {
            let arc = try #require(Plane.Arc.quadrant(center: at(0, 0), radius: 1))
            let path = Plane.Path(subpaths: [.init(start: at(1, 0), segments: [.arc(arc)], isClosed: false)])
            #expect(try path.flattened(tolerance: 1e-20).segmentCount == 65536)
        }

        @Test
        func `a curve flattened more finely than its numbers allow stops after 16 halvings`() throws {
            let curve = Plane.Bezier.quadratic(from: at(0, 0), control: at(1, 1), to: at(2, 0))
            let path = Plane.Path(subpaths: [.init(start: at(0, 0), segments: [.bezier(curve)], isClosed: false)])
            #expect(try path.flattened(tolerance: 1e-300).segmentCount == 65536)
        }

        @Test
        func `a line whose direction is too short to square has no projection`() throws {
            let line = try Plane.Line(point: at(0, 0), direction: Plane.Vector<2>(dx: 1e-200, dy: 0))
            #expect(line.projection(of: at(1, 1)) == nil)
            #expect(line.reflection(of: at(1, 1)) == nil)
            #expect(line.distance(to: at(1, 1)) == nil)
        }

        @Test
        func `a line crosses the sides of a shape, and passes over a side without length`() throws {
            let line = try Plane.Line(from: at(-1, 0.5), to: at(3, 0.5))
            let square = Plane.Ngon<5>([at(0, 0), at(1, 0), at(1, 0), at(1, 1), at(0, 1)])
            #expect(line.intersections(with: square) == [at(1, 0.5), at(0, 0.5)])
            let above = try Plane.Line(from: at(-1, 1.5), to: at(3, 2.5))
            #expect(above.intersections(with: square).isEmpty)
            let edge = try Plane.Line(from: at(-1, -1), to: at(2, 2))
            #expect(edge.intersections(with: square) == [at(0, 0), at(1, 1), at(1, 1), at(0, 0)])
        }

        @Test
        func `a polygon without area has no middle to scale about`() throws {
            let flat = try Plane.Polygon(vertices: [at(0, 0), at(1, 0), at(2, 0)])
            #expect(flat.centroid == nil)
            #expect(flat.scaled(by: 2) == nil)
            #expect(!flat.isClockwise)
            #expect(!flat.isCounterClockwise)
        }

        @Test
        func `a polygon with a notch is not convex, whichever way it runs`() throws {
            let notched = try Plane.Polygon(vertices: [at(0, 0), at(4, 0), at(4, 4), at(2, 1), at(0, 4)])
            #expect(!notched.isConvex)
            #expect(!notched.reversed.isConvex)
            let square = try Plane.Polygon(vertices: [at(0, 0), at(4, 0), at(4, 4), at(0, 4)])
            #expect(square.isConvex)
            #expect(square.reversed.isConvex)
        }

        @Test
        func `an arc of a whole turn or more passes every angle, and one of no turn only its own`() throws {
            let half = Double.pi / 2
            for (start, end, count) in [(0, 2 * .pi, 4), (1, 1 - 2 * .pi, 4), (0, 5 * .pi, 4), (0, 0, 1), (half, 0, 2), (0, 3 * half, 4), (3 * half, 5 * half, 3)] {
                let arc = try #require(Plane.Arc(center: at(0, 0), radius: 1, start: Radians(_unchecked: start), end: Radians(_unchecked: end)))
                let points = [at(1, 0), at(0, 1), at(-1, 0), at(0, -1)]
                #expect(points.filter(arc.contains).count == count, "\(start) to \(end)")
                #expect(points.filter(Plane.Ellipse.Arc(arc).contains).count == count, "\(start) to \(end)")
            }
        }

        @Test
        func `the bounds of a clockwise arc are those of the arc run back`() throws {
            let forward = try #require(Plane.Arc(center: at(0, 0), radius: 2, start: Radians(_unchecked: 0.25 * .pi), end: Radians(_unchecked: 0.75 * .pi)))
            let backward = try #require(Plane.Arc(center: at(0, 0), radius: 2, start: Radians(_unchecked: 0.75 * .pi), end: Radians(_unchecked: 0.25 * .pi)))
            #expect(isNear(Plane.bounds(of: forward).ury.underlying, 2))
            #expect(isNear(Plane.bounds(of: backward).ury.underlying, 2))
            #expect(isNear(Plane.bounds(of: backward).lly.underlying, 2.0.squareRoot()))
        }

        @Test
        func `a point off an arc by the whole tolerance is not on it`() throws {
            let arc = try #require(Plane.Arc.quadrant(center: at(0, 0), radius: 1))
            #expect(arc.contains(at(1 + 99 * Double.ulpOfOne, 0)))
            #expect(!arc.contains(at(1 + 100 * Double.ulpOfOne, 0)))
            let elliptical = Plane.Ellipse.Arc(arc)
            #expect(elliptical.contains(at(1 + 499 * Double.ulpOfOne, 0)))
            #expect(!elliptical.contains(at(1 + 500 * Double.ulpOfOne, 0)))
        }

        @Test
        func `an ellipse, a triangle and a polygon that differ from nothing by the smallest step count as nothing`() throws {
            let step = Double.ulpOfOne
            #expect(Plane.Circle(Plane.Ellipse(center: at(0, 0), semiaxes: .init(major: 1, minor: 1))) != nil)
            #expect(Plane.Circle(Plane.Ellipse(center: at(0, 0), semiaxes: try .init(major: 1 + step, minor: 1))) == nil)
            #expect(Plane.Circle.circumcircle(of: Plane.Triangle(a: at(0, 0), b: at(1, 0), c: at(0, step / 2))) == nil)
            #expect(Plane.Circle.circumcircle(of: Plane.Triangle(a: at(0, 0), b: at(1, 0), c: at(0, step))) != nil)
            #expect(try Plane.Polygon(vertices: [at(0, 0), at(1, 0), at(0, step)]).centroid == nil)
            #expect(try Plane.Polygon(vertices: [at(0, 0), at(1, 0), at(0, 2 * step)]).centroid != nil)
        }

        @Test
        func `a path keeps an arc of up to 4096 quarter turns and leaves out a longer one`() throws {
            for (quarters, pieces) in [(4096.0, 4096), (4097, 0)] {
                let end = Radians(_unchecked: quarters * (Double.pi / 2))
                let arc = try #require(Plane.Arc(center: at(0, 0), radius: 1, start: .zero, end: end))
                let path = Plane.Path(subpaths: [.init(start: at(1, 0), segments: [.arc(arc)], isClosed: false)])
                #expect(try path.flattened(tolerance: 2).segmentCount == pieces)
            }
        }

        @Test
        func `a ray too short to square meets only its origin`() throws {
            let ray = try Plane.Ray(origin: at(1, 1), direction: Plane.Vector<2>(dx: 1e-200, dy: 0))
            #expect(ray.unitDirection == nil)
            #expect(ray.contains(at(1, 1)))
            #expect(!ray.contains(at(2, 1)))
            #expect(ray.closest(to: at(3, 4)) == at(1, 1))
            #expect(ray.distance(to: at(4, 5)) == 5)
        }

        @Test
        func `a ray meets a segment at either end of it`() throws {
            let ray = try Plane.Ray(origin: at(0, 0), direction: Plane.Vector<2>(dx: 1, dy: 0))
            #expect(ray.intersection(with: Plane.LineSegment(start: at(2, 1), end: at(2, 0))) == at(2, 0))
            #expect(ray.intersection(with: Plane.LineSegment(start: at(2, 0), end: at(2, 1))) == at(2, 0))
            #expect(ray.intersection(with: Plane.LineSegment(start: at(2, 2), end: at(2, 1))) == nil)
        }

        @Test
        func `a rotation of the plane written from its second axis to its first turns back`() throws {
            let angle = Radians(_unchecked: 0.5)
            let there = try Rotation<2, Double>.Plane(first: .primary, second: .secondary, angle: angle)
            let back = try Rotation<2, Double>.Plane(first: .secondary, second: .primary, angle: angle)
            #expect(Rotation(there).angle.underlying == 0.5)
            #expect(Rotation(back).angle.underlying == -0.5)
            #expect(Rotation(planes: [there, back]).angle.underlying == 0)
        }

        private func area(_ triangles: [Plane.Triangle]) -> [Double] { triangles.map { $0.area.underlying } }

        @Test
        func `triangles cover a polygon with a notch or a corner on a straight side, and none is flat`() throws {
            let notched = try Plane.Polygon(vertices: [at(0, 0), at(4, 0), at(4, 4), at(2, 1), at(0, 4)])
            let parts = area(try #require(notched.triangulate()))
            #expect(parts.count == 3)
            #expect(isNear(parts.reduce(0, +), notched.area.underlying))
            let straight = try Plane.Polygon(vertices: [at(1, 0), at(2, 0), at(2, 2), at(0, 2), at(0, 0)])
            let pieces = area(try #require(straight.triangulate()))
            #expect(pieces.count == 3)
            #expect(pieces.allSatisfy { $0 > 0 })
            #expect(isNear(pieces.reduce(0, +), 4))
        }

        @Test
        func `a polygon on one line has no triangles`() throws {
            let flat = try Plane.Polygon(vertices: [at(0, 0), at(1, 0), at(2, 0), at(3, 0)])
            #expect(flat.triangulate() == nil)
        }
    }
#endif
