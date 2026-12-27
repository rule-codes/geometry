#if Affine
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
    public import Ellipse

    extension Arc where Point: Geometry.Planar, Radius == Point.Component, Angular == Point.Component {

        @inlinable
        public init?(
            center: Point,
            radius: Point.Plane.Radius,
            start: Angle.Radian.Value<Point.Component>,
            end: Angle.Radian.Value<Point.Component>
        ) {
            do {
                let magnitude = try Magnitude(validating: radius.underlying)
                let interval = try Angle.Sweep(start: start, amount: end - start)
                self.init(center: center, radius: magnitude, interval: interval)
            } catch {
                return nil
            }
        }

        @inlinable
        public var measure: Point.Plane.Radius {
            Point.Plane.Radius.quantized(radius.value)
        }

        @inlinable
        public var start: Angle.Radian.Value<Point.Component> { interval.start }

        @inlinable
        public var end: Angle.Radian.Value<Point.Component> { interval.end }

        @inlinable
        public var sweep: Angle.Radian.Value<Point.Component> { interval.amount }

        @inlinable
        public func map<Result: Geometry.Planar, Failure: Swift::Error>(
            _ transform: (Point) throws(Failure) -> Result
        ) throws(Failure) -> Arc<Result, Radius, Angular> {
            Arc<Result, Radius, Angular>(center: try transform(center), radius: radius, interval: interval)
        }
    }

    extension Arc where Point: Geometry.Planar, Radius == Point.Component, Angular == Point.Component, Point.Component: BinaryFloatingPoint {

        @inlinable
        public static func semicircle(
            center: Point,
            radius: Point.Plane.Radius,
            start: Angle.Radian.Value<Point.Component> = .zero
        ) -> Self? {
            Self(
                center: center,
                radius: radius,
                start: start,
                end: start + .pi.full
            )
        }
    }

    extension Arc where Point: Geometry.Planar, Radius == Point.Component, Angular == Point.Component, Point.Component: BinaryFloatingPoint {

        @inlinable
        public static func circle(center: Point, radius: Point.Plane.Radius) -> Self? {
            Self(
                center: center,
                radius: radius,
                start: .zero,
                end: .pi.two
            )
        }

        @inlinable
        public static func quadrant(
            center: Point,
            radius: Point.Plane.Radius,
            start: Angle.Radian.Value<Point.Component> = .zero
        ) -> Self? {
            Self(
                center: center,
                radius: radius,
                start: start,
                end: start + .pi.half
            )
        }
    }

    extension Arc where Point: Geometry.Planar, Radius == Point.Component, Angular == Point.Component, Point.Component: AdditiveArithmetic & Comparable {

        @inlinable
        public var isCounterClockwise: Bool {
            sweep.underlying > .zero
        }
    }

    extension Arc where Point: Geometry.Planar, Radius == Point.Component, Angular == Point.Component, Point.Component: BinaryFloatingPoint {

        @inlinable
        public var isFullCircle: Bool {
            sweep.underlying.magnitude >= Angle.Radian.Value<Point.Component>.pi.two.underlying
        }
    }

    extension Arc where Point: Geometry.Planar, Radius == Point.Component, Angular == Point.Component, Point.Component: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public func point(at t: Scale<1, Point.Component>) -> Point {
            let angle = t.value == 1 ? end : start + t * sweep
            return Point(
                x: center.x + measure * angle.cos,
                y: center.y + measure * angle.sin
            )
        }

        @inlinable
        public func tangent(at t: Scale<1, Point.Component>) -> Point.Plane.Vector<2> {
            let angle = start + t * sweep

            let sign: Point.Component = sweep.underlying >= 0 ? 1 : -1
            return Point.Plane.Vector(
                dx: Linear<Point.Component, Point.Frame>.Dx.quantized(-sign * angle.sin.value),
                dy: Linear<Point.Component, Point.Frame>.Dy.quantized(sign * angle.cos.value)
            )
        }
    }

    extension Arc where Point: Geometry.Planar, Radius == Point.Component, Angular == Point.Component, Point.Component: BinaryFloatingPoint {

        @inlinable
        public var length: Point.Plane.ArcLength {

            measure * Scale(sweep.underlying.magnitude)
        }
    }

    extension Arc where Point: Geometry.Planar, Radius == Point.Component, Angular == Point.Component, Point.Component: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public var boundingBox: Point.Plane.Rectangle { Point.Plane.bounds(of: map { $0.planar }) }
    }

    extension Arc where Point: Geometry.Planar, Radius == Point.Component, Angular == Point.Component, Point.Component: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public func contains(_ point: Point) -> Bool {

            let dist = center.distance(to: point)
            guard (dist.underlying - radius.value).magnitude < Point.Component.ulpOfOne * Point.Component(100) else { return false }

            let dx = point.x - center.x
            let dy = point.y - center.y
            let pointAngle: Angle.Radian.Value<Point.Component> = Angle.Radian.Value.atan2(y: dy, x: dx)

            return angleIsInArc(pointAngle)
        }

        @inlinable
        func angleIsInArc(_ angle: Angle.Radian.Value<Point.Component>) -> Bool {
            let normAngle = angle.normalized
            let normStart = start.normalized
            let normEnd = end.normalized

            guard sweep.underlying >= 0 else {
                guard normStart >= normEnd else {
                    return normAngle <= normStart || normAngle >= normEnd
                }
                return normAngle <= normStart && normAngle >= normEnd
            }
            guard normStart <= normEnd else {
                return normAngle >= normStart || normAngle <= normEnd
            }
            return normAngle >= normStart && normAngle <= normEnd
        }
    }

    extension Arc where Point: Geometry.Planar, Radius == Point.Component, Angular == Point.Component, Point.Component: BinaryFloatingPoint {

        @inlinable
        public func translated<Failure: Swift::Error>(
            by vector: Point.Plane.Vector<2>,
            using relationship: Affine<Point, Displacement::Displacement<2, Point.Component>, Failure>
        ) throws(Failure) -> Self {
            let offset = Displacement::Displacement<2, Point.Component>(components: Vector::Vector(vector.components))
            return Self(center: try relationship.translated(center, by: offset), radius: radius, interval: interval)
        }

        @inlinable
        public func scaled(by factor: Scale<1, Point.Component>) -> Self? {
            do {
                return Self(center: center, radius: try Magnitude(validating: radius.value * factor.value), interval: interval)
            } catch {
                return nil
            }
        }
    }

    extension Arc where Point: Geometry.Planar, Radius == Point.Component, Angular == Point.Component, Point.Component: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public func transformed<Target>(
            by map: Matrix::Matrix<2, 3, Point.Component>,
            to space: Target.Type
        ) -> Geometry<Point.Component, Target>.Ellipse.Arc? {
            Point.Plane.Ellipse.Arc(self.map { $0.planar }).transformed(by: map, to: space)
        }

        @inlinable
        public func transformed(by map: Matrix::Matrix<2, 3, Point.Component>) -> Ellipse<Point, Radius, Radius>.Arc? {
            transformed(by: map, to: Point.Frame.self)?.map(Point.init(planar:))
        }
    }

#endif
