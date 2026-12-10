#if Affine
    import Affine
    import Displacement
    import Point
    import Vector
    public import Tagged
    public import Scale
    import Angle
    import Trigonometry
    public import Space
    public import Linear
    public import Line
    public import Ray
    public import Ball
    public import Segment

    extension Ray where Point: Geometry.Planar, Displacement == Linear<Point.Component, Point.Frame>.Vector<2>, Point.Component: AdditiveArithmetic {

        @inlinable
        public init(from origin: Point, through point: Point) throws(Line<Point, Displacement>.Error) {
            try self.init(line: Line(from: origin, to: point))
        }
    }

    extension Ray where Point: Geometry.Planar, Displacement == Linear<Point.Component, Point.Frame>.Vector<2>, Point.Component: FloatingPoint {

        @inlinable
        public init(origin: Point, in cardinalDirection: Point.Plane.Direction) throws(Line<Point, Displacement>.Error) {
            try self.init(origin: origin, direction: cardinalDirection.unitVector)
        }
    }

    extension Ray where Point: Geometry.Planar, Displacement == Linear<Point.Component, Point.Frame>.Vector<2>, Point.Component: FloatingPoint {

        @inlinable
        public var unitDirection: Point.Plane.Vector<2>? {
            let normalized = Linear<Point.Component, Point.Frame>.Vector.normalized(direction)
            guard normalized.length.underlying > 0 else { return nil }
            return normalized
        }
    }

    extension Ray where Point: Geometry.Planar, Displacement == Linear<Point.Component, Point.Frame>.Vector<2>, Point.Component: FloatingPoint {

        @inlinable
        public func point(at t: Scale<1, Point.Component>) -> Point {
            Point(
                x: origin.x + t * direction.dx,
                y: origin.y + t * direction.dy
            )
        }

        @inlinable
        public func contains(_ point: Point) -> Bool {
            let lenSq = direction.dx * direction.dx + direction.dy * direction.dy
            guard lenSq > .zero else { return point.planar == origin.planar }
            let vx: Linear<Point.Component, Point.Frame>.Dx = point.x - origin.x
            let vy: Linear<Point.Component, Point.Frame>.Dy = point.y - origin.y
            let t: Scale<1, Point.Component> = (direction.dx * vx + direction.dy * vy) / lenSq
            guard t >= 0 else { return false }
            let distance = point.distance(to: self.point(at: t))
            let tolerance: Linear<Point.Component, Point.Frame>.Area = Tagged(Point.Component.ulpOfOne * 100)
            return distance * distance < tolerance
        }
    }

    extension Ray where Point: Geometry.Planar, Displacement == Linear<Point.Component, Point.Frame>.Vector<2>, Point.Component: FloatingPoint {

        @inlinable
        public func distance(to point: Point) -> Point.Plane.Distance {
            point.distance(to: closest(to: point))
        }

        @available(*, deprecated, renamed: "closest(to:)")
        @inlinable
        public func closestPoint(to point: Point) -> Point {
            closest(to: point)
        }

        @inlinable
        public func closest(to point: Point) -> Point {

            let lenSq = direction.dx * direction.dx + direction.dy * direction.dy
            guard lenSq > .zero else { return origin }

            let vx = point.x - origin.x
            let vy = point.y - origin.y

            let t: Scale<1, Point.Component> = max(0, (direction.dx * vx + direction.dy * vy) / lenSq)

            return self.point(at: t)
        }
    }

    extension Ray where Point: Geometry.Planar, Displacement == Linear<Point.Component, Point.Frame>.Vector<2>, Point.Component: FloatingPoint {

        @inlinable
        public func intersection(with other: Self) -> Point? {
            let d1x = direction.dx
            let d1y = direction.dy
            let d2x = other.direction.dx
            let d2y = other.direction.dy

            let cross = d1x * d2y - d1y * d2x

            guard abs(cross) > .zero else { return nil }

            let dpx: Linear<Point.Component, Point.Frame>.Dx = other.origin.x - origin.x
            let dpy: Linear<Point.Component, Point.Frame>.Dy = other.origin.y - origin.y

            let t1: Scale<1, Point.Component> = (dpx * d2y - dpy * d2x) / cross
            let t2: Scale<1, Point.Component> = (dpx * d1y - dpy * d1x) / cross

            guard t1 >= 0 && t2 >= 0 else { return nil }

            return point(at: t1)
        }

        @inlinable
        public func intersection(with line: Point.Plane.Line) -> Point? {
            let d1x = direction.dx
            let d1y = direction.dy
            let d2x = line.direction.dx
            let d2y = line.direction.dy

            let cross = d1x * d2y - d1y * d2x

            guard abs(cross) > .zero else { return nil }

            let dpx: Linear<Point.Component, Point.Frame>.Dx = line.point.x - origin.x
            let dpy: Linear<Point.Component, Point.Frame>.Dy = line.point.y - origin.y

            let t: Scale<1, Point.Component> = (dpx * d2y - dpy * d2x) / cross

            guard t >= 0 else { return nil }

            return point(at: t)
        }

        @inlinable
        public func intersection(with segment: Segment::Segment<Point>) -> Point? {
            let d1x = direction.dx
            let d1y = direction.dy
            let displacement = Displacement(dx: segment.end.x - segment.start.x, dy: segment.end.y - segment.start.y)
            let d2x = displacement.dx
            let d2y = displacement.dy

            let cross = d1x * d2y - d1y * d2x

            guard abs(cross) > .zero else { return nil }

            let dpx: Linear<Point.Component, Point.Frame>.Dx = segment.start.x - origin.x
            let dpy: Linear<Point.Component, Point.Frame>.Dy = segment.start.y - origin.y

            let t1: Scale<1, Point.Component> = (dpx * d2y - dpy * d2x) / cross
            let t2: Scale<1, Point.Component> = (dpx * d1y - dpy * d1x) / cross

            guard t1 >= 0 && t2 >= 0 && t2 <= 1 else { return nil }

            return point(at: t1)
        }

        @inlinable
        public func intersection(with circle: Ball::Ball<Point, Point.Component>) -> [Point] where Point.Component: Magnitude.Scalar {

            let lineIntersections = circle.intersection(with: line)

            return lineIntersections.filter { point in
                let vx = point.x - origin.x
                let vy = point.y - origin.y
                let dot = direction.dx * vx + direction.dy * vy
                return dot.underlying >= 0
            }
        }

        @inlinable
        public func intersections<let N: Int>(with ngon: Point.Plane.Ngon<N>) -> [Point]
        where Point.Component: AdditiveArithmetic {
            var result: [Point] = []
            let edges = ngon.edges
            for i in 0..<N {
                let edge = edges.segments[i]
                if let point = intersection(with: Segment::Segment(start: Point(planar: edge.start), end: Point(planar: edge.end))) {
                    result.append(point)
                }
            }
            return result
        }
    }

#endif
