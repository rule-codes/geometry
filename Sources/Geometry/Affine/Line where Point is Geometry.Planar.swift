#if Affine
    import Affine
    import Displacement
    import Point
    import Vector
    public import Tagged
    public import Scale
    import Angle
    import Trigonometry
    public import Linear
    public import Line
    public import Segment

    extension Line where Point: Geometry.Planar, Displacement == Linear<Point.Component, Point.Frame>.Vector<2>, Point.Component: AdditiveArithmetic {

        @inlinable
        public init(from start: Point, to end: Point) throws(Error) {
            try self.init(point: start, direction: .init(dx: end.x - start.x, dy: end.y - start.y))
        }

        @inlinable
        public init(extending segment: Segment::Segment<Point>) throws(Error) {
            try self.init(from: segment.start, to: segment.end)
        }
    }

    extension Line where Point: Geometry.Planar, Displacement == Linear<Point.Component, Point.Frame>.Vector<2>, Point.Component: FloatingPoint {

        @inlinable
        public var normalizedDirection: Displacement {
            direction.normalized
        }

        @inlinable
        public func point(at t: Scale<1, Point.Component>) -> Point {
            Point(
                x: point.x + t * direction.dx,
                y: point.y + t * direction.dy
            )
        }

        @inlinable
        public func distance(to other: Point) -> Point.Plane.Distance? {
            let mag = direction.length
            guard mag.underlying != 0 else { return nil }
            let v = Displacement(dx: other.x - point.x, dy: other.y - point.y)
            let cross = direction.dx * v.dy - direction.dy * v.dx
            return Point.Plane.Distance(_unchecked: cross.underlying.magnitude / mag.underlying)
        }

        @inlinable
        public func intersection(with other: Self) -> Point? {
            let cross = direction.dx * other.direction.dy - direction.dy * other.direction.dx
            guard abs(cross) > .zero else { return nil }
            let dpx: Linear<Point.Component, Point.Frame>.Dx = other.point.x - point.x
            let dpy: Linear<Point.Component, Point.Frame>.Dy = other.point.y - point.y
            let t: Scale<1, Point.Component> = (dpx * other.direction.dy - dpy * other.direction.dx) / cross
            return self.point(at: t)
        }

        @inlinable
        public func projection(of other: Point) -> Point? {
            let lenSq = direction.dx * direction.dx + direction.dy * direction.dy
            guard lenSq != .zero else { return nil }
            let vx: Linear<Point.Component, Point.Frame>.Dx = other.x - point.x
            let vy: Linear<Point.Component, Point.Frame>.Dy = other.y - point.y
            let dot = direction.dx * vx + direction.dy * vy
            let t: Scale<1, Point.Component> = dot / lenSq
            return self.point(at: t)
        }

        @inlinable
        public func reflection(of other: Point) -> Point? {
            guard let projected = projection(of: other) else { return nil }
            let dx = projected.x - other.x
            let dy = projected.y - other.y
            return Point(
                x: other.x + 2 * dx,
                y: other.y + 2 * dy
            )
        }

        @inlinable
        public func intersections<let N: Int>(with ngon: Point.Plane.Ngon<N>) -> [Point] {
            var result: [Point] = []
            result.reserveCapacity(N)
            let vertices = ngon.vertices
            for i in vertices.indices {
                let start = Point(planar: vertices[i])
                let end = Point(planar: i + 1 < vertices.count ? vertices[i + 1] : vertices[0])
                let segLine: Self
                do {
                    segLine = try Self(from: start, to: end)
                } catch {
                    continue
                }
                guard let pt = intersection(with: segLine) else { continue }
                let displacement = segLine.direction
                let lenSq = displacement.dx * displacement.dx + displacement.dy * displacement.dy
                let vx: Linear<Point.Component, Point.Frame>.Dx = pt.x - start.x
                let vy: Linear<Point.Component, Point.Frame>.Dy = pt.y - start.y
                let t: Scale<1, Point.Component> = (displacement.dx * vx + displacement.dy * vy) / lenSq
                if t >= 0 && t <= 1 {
                    result.append(pt)
                }
            }
            return result
        }
    }

#endif
