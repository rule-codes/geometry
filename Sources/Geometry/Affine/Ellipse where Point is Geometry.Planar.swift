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
    public import Rotation
    public import Space
    public import Linear
    public import Numeric
    public import Cardinal

    extension Ellipse where Point: Geometry.Planar, Length == Point.Component, Angular == Point.Component {

        @inlinable
        public init(center: Point, semiaxes: Semiaxes) {
            self.init(center: center, semiaxes: semiaxes, orientation: .identity)
        }

        @inlinable
        public init?(center: Point, semiaxes: Semiaxes, rotation: Angle.Radian.Value<Angular>) {
            guard let orientation = Self.orientation(rotation) else { return nil }
            self.init(center: center, semiaxes: semiaxes, orientation: orientation)
        }

        @inlinable
        public init(_ circle: Ball<Point, Length>) {
            self.init(center: circle.center, semiaxes: Semiaxes(radius: circle.radius))
        }

        @inlinable
        public static func orientation(_ rotation: Angle.Radian.Value<Angular>) -> Rotation<2, Angular>? {
            guard rotation.underlying != 0 else { return .identity }
            do {
                return Rotation(try Rotation<2, Angular>.Plane(first: .primary, second: .secondary, angle: rotation))
            } catch {
                return nil
            }
        }

        @inlinable
        public var rotation: Angle.Radian.Value<Angular> {
            var total: Angular = 0
            for plane in orientation.planes {
                total += plane.first.underlying < plane.second.underlying ? plane.angle.underlying : -plane.angle.underlying
            }
            return Angle.Radian.Value(_unchecked: total)
        }

        @inlinable
        public func axis(_ axis: Axis) -> Point.Plane.Length {
            Point.Plane.Length.quantized(semiaxes.length(axis).value * 2)
        }

        @inlinable
        public var eccentricity: Scale<1, Angular> {
            let a = semiaxes.major.value
            let b = semiaxes.minor.value
            return Scale(((a * a - b * b) / (a * a)).squareRoot())
        }

        @inlinable
        public var focalDistance: Point.Plane.Distance {
            let a = semiaxes.major.value
            let b = semiaxes.minor.value
            return Point.Plane.Distance.quantized((a * a - b * b).squareRoot())
        }

        @inlinable
        public var perimeter: Point.Plane.Perimeter {
            let a = semiaxes.major.value
            let b = semiaxes.minor.value
            let diff = a - b
            let sum = a + b
            let h = (diff * diff) / (sum * sum)
            let factor = 1 + 3 * h / (10 + (4 - 3 * h).squareRoot())
            return Point.Plane.Perimeter.quantized(Angular.pi * sum * factor)
        }

        @inlinable
        public var isCircle: Bool {
            semiaxes.major == semiaxes.minor
        }

        @inlinable
        public func translated<Failure: Swift::Error>(
            by vector: Point.Plane.Vector<2>,
            using relationship: Affine<Point, Displacement::Displacement<2, Point.Component>, Failure>
        ) throws(Failure) -> Self {
            let offset = Displacement::Displacement<2, Point.Component>(components: Vector::Vector(vector.components))
            return Self(center: try relationship.translated(center, by: offset), semiaxes: semiaxes, orientation: orientation)
        }

        @inlinable
        public func scaled(by factor: Scale<1, Point.Component>) -> Self? {
            do {
                let scaled = try Semiaxes(major: semiaxes.major.value * factor.value, minor: semiaxes.minor.value * factor.value)
                return Self(center: center, semiaxes: scaled, orientation: orientation)
            } catch {
                return nil
            }
        }

        @inlinable
        public func rotated(by angle: Angle.Radian.Value<Angular>) -> Self? {
            Self(center: center, semiaxes: semiaxes, rotation: rotation + angle)
        }
    }

    extension Ellipse
    where Point: Geometry.Planar, Length == Point.Component, Angular == Point.Component, Angular: Numeric.Transcendental {

        @inlinable
        public var foci: (f1: Point, f2: Point) {
            let c = focalDistance.underlying
            let dx = c * rotation.cos.value
            let dy = c * rotation.sin.value
            return (
                Point(x: center.x - Point.Plane.Width.quantized(dx), y: center.y - Point.Plane.Height.quantized(dy)),
                Point(x: center.x + Point.Plane.Width.quantized(dx), y: center.y + Point.Plane.Height.quantized(dy))
            )
        }

        @inlinable
        public var area: Point.Plane.Area {
            Point.Plane.Area.quantized(Angular.pi * semiaxes.major.value * semiaxes.minor.value)
        }

        @inlinable
        public func point(at t: Angle.Radian.Value<Angular>) -> Point {
            let x = semiaxes.major.value * t.cos.value
            let y = semiaxes.minor.value * t.sin.value
            let cosR = rotation.cos.value
            let sinR = rotation.sin.value
            return Point(
                x: Point.Plane.X.quantized(center.x.underlying + x * cosR - y * sinR),
                y: Point.Plane.Y.quantized(center.y.underlying + x * sinR + y * cosR)
            )
        }

        @inlinable
        public func vertices(count: Cardinal) -> [Point] {
            let total = Int(bitPattern: count)
            guard total > 0 else { return [] }
            return (0..<total).map { index in
                point(at: Angle.Radian.Value(_unchecked: 2 * Angular.pi * Angular(index) / Angular(total)))
            }
        }

        @inlinable
        public func tangent(at t: Angle.Radian.Value<Angular>) -> Point.Plane.Vector<2> {
            let dx = -semiaxes.major.value * t.sin.value
            let dy = semiaxes.minor.value * t.cos.value
            let cosR = rotation.cos.value
            let sinR = rotation.sin.value
            return Point.Plane.Vector(
                dx: Linear<Point.Component, Point.Frame>.Dx.quantized(dx * cosR - dy * sinR),
                dy: Linear<Point.Component, Point.Frame>.Dy.quantized(dx * sinR + dy * cosR)
            )
        }

        @inlinable
        public func contains(_ point: Point) -> Bool {
            let dx = point.x.underlying - center.x.underlying
            let dy = point.y.underlying - center.y.underlying
            let cosR = rotation.cos.value
            let sinR = rotation.sin.value
            let localX = dx * cosR + dy * sinR
            let localY = -dx * sinR + dy * cosR
            let a = semiaxes.major.value
            let b = semiaxes.minor.value
            return (localX * localX) / (a * a) + (localY * localY) / (b * b) <= 1
        }

        @inlinable
        public var boundingBox: Point.Plane.Rectangle {
            let aSq = semiaxes.major.value * semiaxes.major.value
            let bSq = semiaxes.minor.value * semiaxes.minor.value
            let cos = rotation.cos.value
            let sin = rotation.sin.value
            let halfWidth = Point.Plane.Length.quantized((aSq * cos * cos + bSq * sin * sin).squareRoot())
            let halfHeight = Point.Plane.Length.quantized((aSq * sin * sin + bSq * cos * cos).squareRoot())
            return Point.Plane.Rectangle(
                llx: center.x - halfWidth,
                lly: center.y - halfHeight,
                urx: center.x + halfWidth,
                ury: center.y + halfHeight
            )
        }
    }

#endif
