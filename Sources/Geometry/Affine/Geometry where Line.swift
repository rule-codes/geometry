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

    extension Geometry where Scalar: AdditiveArithmetic {

        public typealias Line = Line::Line<Point<2>, Vector<2>>
    }

    extension Geometry where Scalar: AdditiveArithmetic {
        @inlinable
        public static func vector(of segment: LineSegment) -> Vector<2> {
            .init(from: segment)
        }

        @inlinable
        public static func line(extending segment: LineSegment) throws(Line.Error) -> Line {
            try .init(extending: segment)
        }
    }

    extension Geometry where Scalar: FloatingPoint {
        @available(*, deprecated, message: "rewrite: vector(of: $0).dot(vector(of: $0))")
        @inlinable
        public static func lengthSquared(of segment: LineSegment) -> Scalar {
            let displacement = vector(of: segment)
            return displacement.dot(displacement)
        }

        @inlinable
        public static func length(of segment: LineSegment) -> Length {
            Length(vector(of: segment).length.underlying)
        }

        @inlinable
        public static func midpoint(of segment: LineSegment) -> Point<2> {
            point(on: segment, at: Scale(Scalar(1) / 2))
        }

        @inlinable
        public static func point(on segment: LineSegment, at t: Scale<1, Scalar>) -> Point<2> {
            let dx = segment.end.x - segment.start.x
            let dy = segment.end.y - segment.start.y
            return Point(x: segment.start.x + t * dx, y: segment.start.y + t * dy)
        }

        @inlinable
        public static func intersects(_ first: LineSegment, _ second: LineSegment) -> Bool {
            intersection(first, second) != nil
        }

        @inlinable
        public static func intersections<let N: Int>(
            of segment: LineSegment,
            with ngon: Ngon<N>
        ) -> [Point<2>] {
            var result: [Point<2>] = []
            let edges = ngon.edges
            for i in 0..<N {
                if let point = intersection(segment, edges.segments[i]) {
                    result.append(point)
                }
            }
            return result
        }
    }

    extension Geometry {

        public typealias LineSegment = Segment::Segment<Point<2>>
    }

    extension Geometry where Scalar: FloatingPoint {

        @inlinable
        public static func distance(from line: Line, to point: Point<2>) -> Distance? {
            line.distance(to: point)
        }

        @inlinable
        public static func intersection(_ line1: Line, _ line2: Line) -> Point<2>? {
            line1.intersection(with: line2)
        }

        @inlinable
        public static func projection(of point: Point<2>, onto line: Line) -> Point<2>? {
            line.projection(of: point)
        }
    }

    extension Geometry where Scalar: FloatingPoint {

        @inlinable
        public static func intersection(_ segment1: LineSegment, _ segment2: LineSegment) -> Point<2>? {
            let d1 = vector(of: segment1)
            let d2 = vector(of: segment2)

            let cross = d1.dx * d2.dy - d1.dy * d2.dx

            guard abs(cross) > .zero else { return nil }

            let dpx: Linear<Scalar, Space>.Dx = segment2.start.x - segment1.start.x
            let dpy: Linear<Scalar, Space>.Dy = segment2.start.y - segment1.start.y

            let t1: Scale<1, Scalar> = (dpx * d2.dy - dpy * d2.dx) / cross
            let t2: Scale<1, Scalar> = (dpx * d1.dy - dpy * d1.dx) / cross

            guard t1 >= 0 && t1 <= 1 && t2 >= 0 && t2 <= 1 else { return nil }

            return point(on: segment1, at: t1)
        }

        @inlinable
        public static func distance(from segment: LineSegment, to point: Point<2>) -> Distance {
            let v = vector(of: segment)

            let lenSq = v.dx * v.dx + v.dy * v.dy

            if lenSq == .zero {
                let dx: Linear<Scalar, Space>.Dx = point.x - segment.start.x
                let dy: Linear<Scalar, Space>.Dy = point.y - segment.start.y

                return sqrt(dx * dx + dy * dy)
            }

            let wx: Linear<Scalar, Space>.Dx = point.x - segment.start.x
            let wy: Linear<Scalar, Space>.Dy = point.y - segment.start.y

            let t: Scale<1, Scalar> = max(0, min(1, (v.dx * wx + v.dy * wy) / lenSq))

            let closest = Self.point(on: segment, at: t)
            let dx: Linear<Scalar, Space>.Dx = point.x - closest.x
            let dy: Linear<Scalar, Space>.Dy = point.y - closest.y

            return sqrt(dx * dx + dy * dy)
        }
    }

#endif
