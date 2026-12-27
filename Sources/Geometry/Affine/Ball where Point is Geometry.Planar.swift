#if Affine
    import Matrix
    public import Affine
    public import Displacement
    import Point
    public import Vector
    public import Tagged
    public import Scale
    public import Angle
    import Trigonometry
    public import Ellipse
    public import Ball
    public import Magnitude
    import Rotation
    public import Space
    public import Linear
    public import Numeric
    import Cardinal
    public import Line
    public import Bezier

    extension Ball where Point: Geometry.Planar, Radius == Point.Component, Point.Component: BinaryFloatingPoint {

        @inlinable
        public init?(_ ellipse: Ellipse<Point, Radius, Radius>) {
            let diff = ellipse.semiaxes.major.value - ellipse.semiaxes.minor.value
            guard diff == 0 || diff.magnitude < Radius.ulpOfOne * ellipse.semiaxes.minor.value else { return nil }
            self.init(center: ellipse.center, radius: ellipse.semiaxes.major)
        }
    }

    extension Ball where Point: Geometry.Planar, Radius == Point.Component {

        @_disfavoredOverload
        @inlinable
        public init(center: Point, radius: Point.Plane.Radius) throws(Magnitude<Radius>.Error) {
            self.init(center: center, radius: try Magnitude(validating: radius.underlying))
        }

        @inlinable
        public var measure: Point.Plane.Radius {
            Point.Plane.Radius(_unchecked: radius.value)
        }

    }

    extension Ball where Point: Geometry.Planar, Radius == Point.Component, Point.Component: AdditiveArithmetic {

        @inlinable
        public init(radius: Point.Plane.Radius) throws(Magnitude<Radius>.Error) {
            try self.init(center: Point(planar: .zero), radius: radius)
        }
    }

    extension Ball where Point: Geometry.Planar, Radius == Point.Component, Point.Component: FloatingPoint {

        @inlinable
        public var diameter: Point.Plane.Magnitude {
            Point.Plane.Magnitude(measure * 2)
        }

        @inlinable
        public var circumference: Point.Plane.Circumference {
            Point.Plane.Circumference(_unchecked: Point.Component(2) * Point.Component.pi * radius.value)
        }

        @inlinable
        public var area: Point.Plane.Area {
            Point.Plane.Area(_unchecked: Point.Component.pi * radius.value * radius.value)
        }

        @inlinable
        public var boundingBox: Point.Plane.Rectangle {
            Point.Plane.Rectangle(
                llx: center.x - measure,
                lly: center.y - measure,
                urx: center.x + measure,
                ury: center.y + measure
            )
        }

        @inlinable
        public func contains(_ point: Point) -> Bool {
            contains(point, boundary: .included)
        }

        @inlinable
        public func contains(_ point: Point, boundary: Point.Plane.Boundary) -> Bool {
            switch boundary {
            case .included: center.distance(to: point) <= measure
            case .excluded: center.distance(to: point) < measure
            }
        }

        @inlinable
        public func contains(_ other: Self) -> Bool {
            center.distance(to: other.center) + other.measure <= measure
        }

        @inlinable
        public func intersects(_ other: Self) -> Bool {
            let dist = center.distance(to: other.center)
            let sumRadii = measure + other.measure
            let diffRadii = measure >= other.measure ? measure - other.measure : other.measure - measure
            return dist <= sumRadii && dist >= diffRadii
        }

        @inlinable
        public func intersection(
            with line: Line::Line<Point, Linear<Point.Component, Point.Frame>.Vector<2>>
        ) -> [Point] {
            let fx = line.point.x.underlying - center.x.underlying
            let fy = line.point.y.underlying - center.y.underlying
            let dx = line.direction.dx.underlying
            let dy = line.direction.dy.underlying
            let r = radius.value

            let a = dx * dx + dy * dy
            let b = Point.Component(2) * (fx * dx + fy * dy)
            let c = fx * fx + fy * fy - r * r

            let discriminant = b * b - Point.Component(4) * a * c

            guard discriminant >= 0 else { return [] }

            if discriminant == 0 {
                let t = -b / (Point.Component(2) * a)
                return [line.point(at: Scale<1, Point.Component>(t))]
            }

            let sqrtDisc = discriminant.squareRoot()
            let t1 = (-b - sqrtDisc) / (Point.Component(2) * a)
            let t2 = (-b + sqrtDisc) / (Point.Component(2) * a)
            return [line.point(at: Scale<1, Point.Component>(t1)), line.point(at: Scale<1, Point.Component>(t2))]
        }

        @inlinable
        public func intersection(with other: Self) -> [Point] {
            let dist = center.distance(to: other.center)
            let sumRadii = measure + other.measure
            let diffRadii = measure >= other.measure ? measure - other.measure : other.measure - measure

            guard dist <= sumRadii && dist >= diffRadii && dist.underlying > 0 else {
                return []
            }

            let d = dist.underlying
            let r1 = radius.value
            let r2 = other.radius.value

            let a = (r1 * r1 - r2 * r2 + d * d) / (Point.Component(2) * d)
            let hSq = r1 * r1 - a * a

            guard hSq.isFinite else { return [] }
            let h = max(hSq, 0).squareRoot()

            let cx = center.x.underlying
            let cy = center.y.underlying
            let ocx = other.center.x.underlying
            let ocy = other.center.y.underlying
            let dirX = (ocx - cx) / d
            let dirY = (ocy - cy) / d
            let px = cx + a * dirX
            let py = cy + a * dirY

            if h == 0 {
                return [Point(x: Point.Plane.X(_unchecked: px), y: Point.Plane.Y(_unchecked: py))]
            }

            return [
                Point(x: Point.Plane.X(_unchecked: px + h * dirY), y: Point.Plane.Y(_unchecked: py - h * dirX)),
                Point(x: Point.Plane.X(_unchecked: px - h * dirY), y: Point.Plane.Y(_unchecked: py + h * dirX)),
            ]
        }

        @inlinable
        public func translated<Failure: Swift::Error>(
            by vector: Point.Plane.Vector<2>,
            using relationship: Affine<Point, Displacement::Displacement<2, Point.Component>, Failure>
        ) throws(Failure) -> Self {
            let offset = Displacement::Displacement<2, Point.Component>(components: Vector::Vector(vector.components))
            return Self(center: try relationship.translated(center, by: offset), radius: radius)
        }

        @inlinable
        public func scaled(by factor: Scale<1, Point.Component>) -> Self? {
            do {
                return try Self(center: center, radius: factor * measure)
            } catch {
                return nil
            }
        }

        @inlinable
        public func scaled(by factor: Scale<1, Point.Component>, about point: Point) -> Self? {
            let f = factor.value
            let px = point.x.underlying
            let py = point.y.underlying
            let cx = center.x.underlying
            let cy = center.y.underlying
            let newCenter = Point(
                x: Point.Plane.X(_unchecked: px + f * (cx - px)),
                y: Point.Plane.Y(_unchecked: py + f * (cy - py))
            )
            do {
                return try Self(center: newCenter, radius: factor * measure)
            } catch {
                return nil
            }
        }

        @inlinable
        public static func incircle(of triangle: Point.Plane.Triangle) -> Self? {
            let sides = triangle.sideLengths
            let ab = sides.ab.underlying
            let bc = sides.bc.underlying
            let ca = sides.ca.underlying

            let perimeter = ab + bc + ca
            guard perimeter > 0 else { return nil }

            let v = triangle.vertices
            let ax = v[0].x.underlying
            let ay = v[0].y.underlying
            let bx = v[1].x.underlying
            let by = v[1].y.underlying
            let cx = v[2].x.underlying
            let cy = v[2].y.underlying

            let centerX = (bc * ax + ca * bx + ab * cx) / perimeter
            let centerY = (bc * ay + ca * by + ab * cy) / perimeter

            let inradius = triangle.area.underlying / (perimeter / 2)

            do {
                return try Self(
                    center: Point(x: Point.Plane.X(_unchecked: centerX), y: Point.Plane.Y(_unchecked: centerY)),
                    radius: Point.Plane.Radius(_unchecked: inradius)
                )
            } catch {
                return nil
            }
        }

        @inlinable
        @inline(__always)
        static func around(
            _ b: (x: Point.Component, y: Point.Component),
            _ c: (x: Point.Component, y: Point.Component)
        ) -> (x: Point.Component, y: Point.Component, radius: Point.Component)? {
            let bSq = b.x * b.x + b.y * b.y
            let cSq = c.x * c.x + c.y * c.y
            let d = Point.Component(2) * (b.x * c.y - b.y * c.x)
            guard d.magnitude > .ulpOfOne * max(bSq, cSq) else { return nil }
            let x = (c.y * bSq - b.y * cSq) / d
            let y = (b.x * cSq - c.x * bSq) / d
            return (x, y, (x * x + y * y).squareRoot())
        }

        @inlinable
        public static func circumcircle(of triangle: Point.Plane.Triangle) -> Self? {
            let v = triangle.vertices
            let ax = v[0].x.underlying
            let ay = v[0].y.underlying
            let b: (x: Point.Component, y: Point.Component) = (v[1].x.underlying - ax, v[1].y.underlying - ay)
            let c: (x: Point.Component, y: Point.Component) = (v[2].x.underlying - ax, v[2].y.underlying - ay)
            let circle: (x: Point.Component, y: Point.Component, radius: Point.Component)
            if Point.Plane.isOrdinary(max(b.x * b.x + b.y * b.y, c.x * c.x + c.y * c.y)) {
                guard let around = around(b, c) else { return nil }
                circle = around
            } else {
                guard let unit = Point.Plane.unit(b, c), let around = around((b.x * unit, b.y * unit), (c.x * unit, c.y * unit)) else { return nil }
                let scale = 1 / unit
                circle = (around.x * scale, around.y * scale, around.radius * scale)
            }
            guard circle.radius.isFinite else { return nil }

            let center = Point(x: Point.Plane.X(_unchecked: ax + circle.x), y: Point.Plane.Y(_unchecked: ay + circle.y))
            do {
                return try Self(center: center, radius: Point.Plane.Radius(_unchecked: circle.radius))
            } catch {
                return nil
            }
        }
    }

    extension Ball where Point: Geometry.Planar, Radius == Point.Component, Point.Component: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public func point(at angle: Angle.Radian.Value<Point.Component>) -> Point {
            Point(
                x: center.x + measure * angle.cos,
                y: center.y + measure * angle.sin
            )
        }

        @inlinable
        public func tangent(at angle: Angle.Radian.Value<Point.Component>) -> Point.Plane.Vector<2> {
            let c = angle.cos.value
            let s = angle.sin.value
            return Point.Plane.Vector(
                dx: Linear<Point.Component, Point.Frame>.Dx.quantized(-s),
                dy: Linear<Point.Component, Point.Frame>.Dy.quantized(c)
            )
        }

        @inlinable
        public func closest(to point: Point) -> Point {
            let vx = point.x.underlying - center.x.underlying
            let vy = point.y.underlying - center.y.underlying
            let len = (vx * vx + vy * vy).squareRoot()
            let r = radius.value
            guard len > 0 else {
                return Point(x: Point.Plane.X(_unchecked: center.x.underlying + r), y: center.y)
            }
            let scale = r / len
            return Point(
                x: Point.Plane.X(_unchecked: center.x.underlying + vx * scale),
                y: Point.Plane.Y(_unchecked: center.y.underlying + vy * scale)
            )
        }
    }

    extension Ball where Point: Geometry.Planar, Radius == Point.Component, Point.Component: BinaryFloatingPoint {

        @inlinable
        public var bezierCurves: [Bezier<Point>] {
            let r = measure
            let k: Point.Plane.Radius = r * Scale(0.5522847498)

            let right = Point(x: center.x + r, y: center.y)
            let bottom = Point(x: center.x, y: center.y - r)
            let left = Point(x: center.x - r, y: center.y)
            let top = Point(x: center.x, y: center.y + r)

            return [
                Bezier(
                    start: right,
                    control1: Point(x: center.x + r, y: center.y - k),
                    control2: Point(x: center.x + k, y: center.y - r),
                    end: bottom
                ),
                Bezier(
                    start: bottom,
                    control1: Point(x: center.x - k, y: center.y - r),
                    control2: Point(x: center.x - r, y: center.y - k),
                    end: left
                ),
                Bezier(
                    start: left,
                    control1: Point(x: center.x - r, y: center.y + k),
                    control2: Point(x: center.x - k, y: center.y + r),
                    end: top
                ),
                Bezier(
                    start: top,
                    control1: Point(x: center.x + k, y: center.y + r),
                    control2: Point(x: center.x + r, y: center.y + k),
                    end: right
                ),
            ]
        }
    }

#endif
