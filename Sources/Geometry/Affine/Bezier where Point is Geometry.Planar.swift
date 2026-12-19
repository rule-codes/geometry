#if Affine
    public import Magnitude
    public import Cardinal
    public import Matrix
    public import Affine
    public import Displacement
    import Point
    public import Vector
    public import Tagged
    public import Scale
    public import Angle
    import Trigonometry
    public import Space
    public import Linear
    public import Numeric
    public import Bezier
    public import Ellipse
    public import Ball

    extension Bezier where Point: Geometry.Planar {

        @inlinable
        public static func linear(from start: Point, to end: Point) -> Self {
            Self(start: start, end: end)
        }

        @inlinable
        public static func quadratic(from start: Point, control: Point, to end: Point) -> Self {
            Self(start: start, control: control, end: end)
        }

        @inlinable
        public static func cubic(from start: Point, control1: Point, control2: Point, to end: Point) -> Self {
            Self(start: start, control1: control1, control2: control2, end: end)
        }
    }

    extension Bezier where Point: Geometry.Planar, Point.Component: FloatingPoint {

        @inlinable
        public func point(at t: Scale<1, Point.Component>) -> Point {
            value(at: t) { a, b, t in Point(planar: a.planar.lerp(to: b.planar, t: t)) }
        }

        @inlinable
        public func derivative(at t: Scale<1, Point.Component>) -> Linear<Point.Component, Point.Frame>.Vector<2>? {
            guard degree > 0 else { return nil }
            let n = Point.Component(degree)
            var differences: [Point.Plane.Point<2>] = []
            differences.reserveCapacity(degree)
            for i in controlPoints.indices.dropLast() {
                let dx = controlPoints[i + 1].x.underlying - controlPoints[i].x.underlying
                let dy = controlPoints[i + 1].y.underlying - controlPoints[i].y.underlying
                differences.append(Point.Plane.Point<2>(x: .init(_unchecked: dx), y: .init(_unchecked: dy)))
            }
            var count = differences.count
            while count > 1 {
                for index in 0..<(count - 1) {
                    differences[index] = differences[index].lerp(to: differences[index + 1], t: t)
                }
                count -= 1
            }
            let p = differences[0]
            return Linear<Point.Component, Point.Frame>.Vector<2>(
                dx: .init(_unchecked: n * p.x.underlying),
                dy: .init(_unchecked: n * p.y.underlying)
            )
        }

        @inlinable
        public func tangent(at t: Scale<1, Point.Component>) -> Linear<Point.Component, Point.Frame>.Vector<2>? {
            guard let d = derivative(at: t) else { return nil }
            let normalized = d.normalized
            guard normalized.length.underlying > 0 else { return nil }
            return normalized
        }

        @inlinable
        public func normal(at t: Scale<1, Point.Component>) -> Linear<Point.Component, Point.Frame>.Vector<2>? {
            guard let tang = tangent(at: t) else { return nil }
            return Linear<Point.Component, Point.Frame>.Vector<2>(
                dx: .init(_unchecked: -tang.dy.underlying),
                dy: .init(_unchecked: tang.dx.underlying)
            )
        }

        @inlinable
        public func split(at t: Scale<1, Point.Component>) -> (left: Self, right: Self) {
            split(at: t) { a, b, t in Point(planar: a.planar.lerp(to: b.planar, t: t)) }
        }

        @inlinable
        public func subdivide(into segments: Cardinal) -> [Point] {
            let count = Int(bitPattern: segments)
            guard count > 0 else { return [] }
            var points: [Point] = []
            points.reserveCapacity(count + 1)
            for i in 0...count {
                points.append(point(at: .init(Point.Component(i) / Point.Component(count))))
            }
            return points
        }

        @inlinable
        public var boundingBoxConservative: Point.Plane.Rectangle {
            var minX = start.x
            var maxX = start.x
            var minY = start.y
            var maxY = start.y
            for point in controlPoints.dropFirst() {
                minX = .min(minX, point.x)
                maxX = .max(maxX, point.x)
                minY = .min(minY, point.y)
                maxY = .max(maxY, point.y)
            }
            return Point.Plane.Rectangle(llx: minX, lly: minY, urx: maxX, ury: maxY)
        }

        @inlinable
        public func length(segments: Cardinal = 100) -> Point.Plane.ArcLength {
            let count = Int(bitPattern: segments)
            guard count > 0 else { return .zero }
            var len: Point.Plane.Length = .zero
            var previous = start
            for i in 1...count {
                let next = point(at: .init(Point.Component(i) / Point.Component(count)))
                len += previous.distance(to: next)
                previous = next
            }
            return len
        }

        @inlinable
        public func translated<Failure: Swift::Error>(
            by vector: Linear<Point.Component, Point.Frame>.Vector<2>,
            using relationship: Affine<Point.Plane.Point<2>, Displacement::Displacement<2, Point.Component>, Failure>
        ) throws(Failure) -> Self {
            let offset = Displacement::Displacement<2, Point.Component>(components: Vector::Vector(vector.components))
            return try map { (point: Point) throws(Failure) -> Point in
                Point(planar: try relationship.translated(point.planar, by: offset))
            }
        }

        @inlinable
        public func scaled(by factor: Scale<1, Point.Component>) -> Self {
            scaled(by: factor, about: start)
        }

        @inlinable
        public func scaled(by factor: Scale<1, Point.Component>, about point: Point) -> Self {
            map { p in
                Point(
                    x: point.x + factor * (p.x - point.x),
                    y: point.y + factor * (p.y - point.y)
                )
            }
        }
    }

    extension Bezier where Point: Geometry.Planar, Point.Component: BinaryFloatingPoint & Numeric.Transcendental & Magnitude::Magnitude.Scalar {

        @inlinable
        public static func approximating(_ ellipse: Ellipse::Ellipse<Point, Point.Component, Point.Component>) -> [Self] {

            let k: Point.Component = Point.Component(0.5522847498307936)

            let cx: Point.Component = ellipse.center.x.underlying
            let cy: Point.Component = ellipse.center.y.underlying
            let a: Point.Component = ellipse.semiaxes.major.value
            let b: Point.Component = ellipse.semiaxes.minor.value
            let cosR: Point.Component = ellipse.orientation.angle.cos.value
            let sinR: Point.Component = ellipse.orientation.angle.sin.value

            func rotated(x: Point.Component, y: Point.Component) -> Point {
                let rx: Point.Component = x * cosR - y * sinR
                let ry: Point.Component = x * sinR + y * cosR
                return Point(
                    x: Point.Plane.X.quantized(cx + rx),
                    y: Point.Plane.Y.quantized(cy + ry)
                )
            }

            let right = rotated(x: a, y: Point.Component(0))
            let top = rotated(x: Point.Component(0), y: b)
            let left = rotated(x: -a, y: Point.Component(0))
            let bottom = rotated(x: Point.Component(0), y: -b)

            let ka: Point.Component = k * a
            let kb: Point.Component = k * b

            let c1Control1 = rotated(x: a, y: kb)
            let c1Control2 = rotated(x: ka, y: b)

            let c2Control1 = rotated(x: -ka, y: b)
            let c2Control2 = rotated(x: -a, y: kb)

            let c3Control1 = rotated(x: -a, y: -kb)
            let c3Control2 = rotated(x: -ka, y: -b)

            let c4Control1 = rotated(x: ka, y: -b)
            let c4Control2 = rotated(x: a, y: -kb)

            return [
                Self.cubic(from: right, control1: c1Control1, control2: c1Control2, to: top),
                Self.cubic(from: top, control1: c2Control1, control2: c2Control2, to: left),
                Self.cubic(from: left, control1: c3Control1, control2: c3Control2, to: bottom),
                Self.cubic(from: bottom, control1: c4Control1, control2: c4Control2, to: right),
            ]
        }

        @inlinable
        public static func approximating(_ circle: Ball::Ball<Point, Point.Component>) -> [Self] {
            approximating(Ellipse::Ellipse(circle))
        }
    }

    extension Bezier where Point: Geometry.Planar, Point.Component: Swift::Numeric {

        @inlinable
        public func transformed<Target>(
            by matrix: Matrix::Matrix<2, 3, Point.Component>,
            to space: Target.Type
        ) -> Bezier<Geometry<Point.Component, Target>.Point<2>> {
            map { $0.planar.transformed(by: matrix, to: space) }
        }

        @inlinable
        public func transformed(by matrix: Matrix::Matrix<2, 3, Point.Component>) -> Self {
            map { Point(planar: $0.planar.transformed(by: matrix, to: Point.Frame.self)) }
        }
    }

    extension Bezier where Point: Geometry.Planar, Point.Component: BinaryFloatingPoint {

        @inlinable
        static func flatten(
            _ points: [(x: Point.Component, y: Point.Component)],
            tolerance: Point.Component,
            depth: Int,
            into result: inout [(x: Point.Component, y: Point.Component, smooth: Bool)]
        ) {
            guard depth > 0, let first = points.first, let last = points.last else { return }
            let chord = (x: last.x - first.x, y: last.y - first.y)
            let squared = chord.x * chord.x + chord.y * chord.y
            var flat = true
            for point in points.dropFirst().dropLast() {
                let offset = (x: point.x - first.x, y: point.y - first.y)
                var along: Point.Component = 0
                if squared > 0 {
                    along = min(max((offset.x * chord.x + offset.y * chord.y) / squared, 0), 1)
                }
                let away = (x: offset.x - along * chord.x, y: offset.y - along * chord.y)
                if (away.x * away.x + away.y * away.y).squareRoot() > tolerance { flat = false }
            }
            if flat { return }
            let halves = halves(points)
            flatten(halves.left, tolerance: tolerance, depth: depth - 1, into: &result)
            if let middle = halves.left.last { result.append((middle.x, middle.y, true)) }
            flatten(halves.right, tolerance: tolerance, depth: depth - 1, into: &result)
        }

        @inlinable
        static func halves(
            _ points: [(x: Point.Component, y: Point.Component)]
        ) -> (left: [(x: Point.Component, y: Point.Component)], right: [(x: Point.Component, y: Point.Component)]) {
            var work = points
            var left: [(x: Point.Component, y: Point.Component)] = []
            var right: [(x: Point.Component, y: Point.Component)] = []
            var remaining = work.count
            while remaining > 0 {
                left.append(work[0])
                right.append(work[remaining - 1])
                remaining -= 1
                var index = 0
                while index < remaining {
                    work[index] = (
                        work[index].x / 2 + work[index + 1].x / 2,
                        work[index].y / 2 + work[index + 1].y / 2
                    )
                    index += 1
                }
            }
            right.reverse()
            return (left, right)
        }
    }

#endif
