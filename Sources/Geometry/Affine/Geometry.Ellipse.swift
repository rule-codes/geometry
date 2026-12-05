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

    public import Space
    public import Linear
    public import Numeric
    public import Cardinal

    extension Geometry {

        public struct Ellipse {

            public var center: Point<2>

            public var semiaxes: Semiaxes

            public var rotation: Angle.Radian.Value<Scalar>

            @inlinable
            public init(
                center: consuming Point<2>,
                semiaxes: consuming Semiaxes,
                rotation: consuming Angle.Radian.Value<Scalar>
            ) {
                self.center = center
                self.semiaxes = semiaxes
                self.rotation = rotation
            }
        }
    }

    extension Geometry.Ellipse: Sendable where Scalar: Sendable {}
    extension Geometry.Ellipse: Equatable where Scalar: Equatable {}
    extension Geometry.Ellipse: Hashable where Scalar: Hashable {}

    #if !hasFeature(Embedded)
        extension Geometry.Ellipse {
            private enum CodingKeys: String, CodingKey {
                case center
                case major = "semiMajor"
                case minor = "semiMinor"
                case rotation
            }
        }

        extension Geometry.Ellipse: Codable where Scalar: Codable {
            public func encode(to encoder: any Encoder) throws {
                var container = encoder.container(keyedBy: CodingKeys.self)
                try container.encode(center, forKey: .center)
                try container.encode(semiaxes.major, forKey: .major)
                try container.encode(semiaxes.minor, forKey: .minor)
                try container.encode(rotation, forKey: .rotation)
            }

            public init(from decoder: any Decoder) throws {
                let container = try decoder.container(keyedBy: CodingKeys.self)
                self.init(
                    center: try container.decode(Geometry.Point<2>.self, forKey: .center),
                    semiaxes: Semiaxes(
                        major: try container.decode(Geometry.Length.self, forKey: .major),
                        minor: try container.decode(Geometry.Length.self, forKey: .minor)
                    ),
                    rotation: try container.decode(Angle.Radian.Value<Scalar>.self, forKey: .rotation)
                )
            }
        }
    #endif

    extension Geometry.Ellipse {

        @available(*, deprecated, message: "rewrite: init(center: $0, semiaxes: .init(major: $1, minor: $2), rotation: $3)")
        @inlinable
        public init(
            center: consuming Geometry.Point<2>,
            semimajor: consuming Geometry.Length,
            semiminor: consuming Geometry.Length,
            rotation: consuming Angle.Radian.Value<Scalar>
        ) {
            self.init(center: center, semiaxes: Semiaxes(major: semimajor, minor: semiminor), rotation: rotation)
        }

        @available(*, deprecated, message: "rewrite: init(center: $0, semiaxes: .init(major: $1, minor: $2), rotation: $3)")
        @inlinable
        public init(
            center: consuming Geometry.Point<2>,
            semiMajor: consuming Geometry.Length,
            semiMinor: consuming Geometry.Length,
            rotation: consuming Angle.Radian.Value<Scalar>
        ) {
            self.init(center: center, semiaxes: Semiaxes(major: semiMajor, minor: semiMinor), rotation: rotation)
        }

        @available(*, deprecated, renamed: "semiaxes.major")
        @inlinable
        public var semimajor: Geometry.Length {
            get { semiaxes.major }
            set { semiaxes.major = newValue }
        }

        @available(*, deprecated, renamed: "semiaxes.minor")
        @inlinable
        public var semiminor: Geometry.Length {
            get { semiaxes.minor }
            set { semiaxes.minor = newValue }
        }

        @available(*, deprecated, renamed: "semiaxes.major")
        @inlinable
        public var semiMajor: Geometry.Length {
            get { semiaxes.major }
            set { semiaxes.major = newValue }
        }

        @available(*, deprecated, renamed: "semiaxes.minor")
        @inlinable
        public var semiMinor: Geometry.Length {
            get { semiaxes.minor }
            set { semiaxes.minor = newValue }
        }
    }

    extension Geometry.Ellipse where Scalar: AdditiveArithmetic {

        @available(*, deprecated, message: "rewrite: init(semiaxes: .init(major: $0, minor: $1))")
        @inlinable
        public init(semimajor: Geometry.Length, semiminor: Geometry.Length) {
            self.init(semiaxes: Semiaxes(major: semimajor, minor: semiminor))
        }

        @available(*, deprecated, message: "rewrite: init(center: $0, semiaxes: .init(major: $1, minor: $2))")
        @inlinable
        public init(center: Geometry.Point<2>, semimajor: Geometry.Length, semiminor: Geometry.Length) {
            self.init(center: center, semiaxes: Semiaxes(major: semimajor, minor: semiminor))
        }

        @available(*, deprecated, message: "rewrite: init(semiaxes: .init(major: $0, minor: $1))")
        @inlinable
        public init(semiMajor: Geometry.Length, semiMinor: Geometry.Length) {
            self.init(semiaxes: Semiaxes(major: semiMajor, minor: semiMinor))
        }

        @available(*, deprecated, message: "rewrite: init(center: $0, semiaxes: .init(major: $1, minor: $2))")
        @inlinable
        public init(center: Geometry.Point<2>, semiMajor: Geometry.Length, semiMinor: Geometry.Length) {
            self.init(center: center, semiaxes: Semiaxes(major: semiMajor, minor: semiMinor))
        }
    }

    extension Geometry.Ellipse where Scalar: AdditiveArithmetic {

        @inlinable
        public init(semiaxes: Semiaxes) {
            self.init(center: .zero, semiaxes: semiaxes, rotation: Angle.Radian.Value(_unchecked: .zero))
        }

        @inlinable
        public init(
            center: Geometry.Point<2>,
            semiaxes: Semiaxes
        ) {
            self.init(
                center: center,
                semiaxes: semiaxes,
                rotation: Angle.Radian.Value(_unchecked: Scalar.zero)
            )
        }
    }

    extension Geometry.Ellipse where Scalar: FloatingPoint {

        @inlinable
        public static func circle(center: Geometry.Point<2>, radius: Geometry.Radius) -> Self {
            Self(center: center, semiaxes: Semiaxes(radius: radius), rotation: Angle.Radian.Value(_unchecked: 0))
        }
    }

    extension Geometry.Ellipse where Scalar: FloatingPoint {

        /// The length of an axis, end to end: twice its semi-axis.
        @inlinable
        public func axis(_ axis: Geometry.Ellipse.Axis) -> Geometry.Length {
            switch axis {
            case .major: semiaxes.major * 2
            case .minor: semiaxes.minor * 2
            }
        }

        @available(*, deprecated, message: "rewrite: axis(.major)")
        @inlinable
        public var majorAxis: Geometry.Length { axis(.major) }

        @available(*, deprecated, message: "rewrite: axis(.minor)")
        @inlinable
        public var minorAxis: Geometry.Length { axis(.minor) }

        @inlinable
        public var eccentricity: Scale<1, Scalar> {

            let aSq = semiaxes.major * semiaxes.major
            let bSq = semiaxes.minor * semiaxes.minor

            return sqrt((aSq - bSq) / aSq)
        }

        @inlinable
        public var focalDistance: Geometry.Distance {

            let aSq = semiaxes.major * semiaxes.major
            let bSq = semiaxes.minor * semiaxes.minor
            return sqrt(aSq - bSq)
        }
    }

    extension Geometry.Ellipse where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public var foci: (f1: Geometry.Point<2>, f2: Geometry.Point<2>) {
            let c: Scalar = focalDistance.underlying
            let cosVal: Scalar = rotation.cos.value
            let sinVal: Scalar = rotation.sin.value

            let dx: Scalar = c * cosVal
            let dy: Scalar = c * sinVal

            return (
                Geometry.Point(
                    x: center.x - Geometry.Width.quantized(dx),
                    y: center.y - Geometry.Height.quantized(dy)
                ),
                Geometry.Point(
                    x: center.x + Geometry.Width.quantized(dx),
                    y: center.y + Geometry.Height.quantized(dy)
                )
            )
        }
    }

    extension Geometry.Ellipse where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public var area: Geometry.Area { Geometry.area(of: self) }
    }

    extension Geometry.Ellipse where Scalar: FloatingPoint {

        @inlinable
        public var perimeter: Geometry.Perimeter {
            let a: Scalar = semiaxes.major.underlying
            let b: Scalar = semiaxes.minor.underlying
            let diff: Scalar = a - b
            let sum: Scalar = a + b
            let h: Scalar = (diff * diff) / (sum * sum)
            let sqrtTerm: Scalar = (4 - 3 * h).squareRoot()
            let hTerm: Scalar = 3 * h / (10 + sqrtTerm)
            let factor: Scalar = 1 + hTerm
            let perimeter: Scalar = Scalar.pi * sum * factor
            return Geometry.Length(perimeter)
        }

        @inlinable
        public var isCircle: Bool {
            semiaxes.major == semiaxes.minor
        }
    }

    extension Geometry.Ellipse where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public func point(at t: Angle.Radian.Value<Scalar>) -> Geometry.Point<2> {
            Geometry.point(of: self, at: t)
        }

        /// Samples `count` evenly spaced vertices around the ellipse perimeter.
        @inlinable
        public func vertices(count: Cardinal) -> [Geometry.Point<2>] {
            let total = Int(bitPattern: count)
            guard total > 0 else { return [] }
            return (0..<total).map { index in
                let angle = Angle.Radian.Value<Scalar>(_unchecked: 2 * Scalar.pi * Scalar(index) / Scalar(total))
                return point(at: angle)
            }
        }

        @inlinable
        public func tangent(at t: Angle.Radian.Value<Scalar>) -> Geometry.Vector<2> {
            let cosT: Scalar = t.cos.value
            let sinT: Scalar = t.sin.value
            let a: Scalar = semiaxes.major.underlying
            let b: Scalar = semiaxes.minor.underlying

            let dx: Scalar = -a * sinT
            let dy: Scalar = b * cosT

            let cosR: Scalar = rotation.cos.value
            let sinR: Scalar = rotation.sin.value

            return Geometry.Vector(
                dx: Linear<Scalar, Space>.Dx.quantized(dx * cosR - dy * sinR),
                dy: Linear<Scalar, Space>.Dy.quantized(dx * sinR + dy * cosR)
            )
        }
    }

    extension Geometry.Ellipse where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public func contains(_ point: Geometry.Point<2>) -> Bool {
            Geometry.contains(self, point: point)
        }
    }

    extension Geometry.Ellipse where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public var boundingBox: Geometry.Rectangle {

            let aSq = semiaxes.major * semiaxes.major
            let bSq = semiaxes.minor * semiaxes.minor

            let cosSq = rotation.cos * rotation.cos
            let sinSq = rotation.sin * rotation.sin

            let halfWidth: Geometry.Length = sqrt(aSq * cosSq + bSq * sinSq)
            let halfHeight: Geometry.Length = sqrt(aSq * sinSq + bSq * cosSq)

            return Geometry.Rectangle(
                llx: center.x - halfWidth,
                lly: center.y - halfHeight,
                urx: center.x + halfWidth,
                ury: center.y + halfHeight
            )
        }
    }

    extension Geometry.Ellipse where Scalar: FloatingPoint {

        @inlinable
        public init(_ circle: Geometry.Circle) {
            self.init(
                center: circle.center,
                semiaxes: .init(major: circle.radius, minor: circle.radius),
                rotation: Angle.Radian.Value(_unchecked: .zero)
            )
        }
    }

    extension Geometry.Ellipse where Scalar: FloatingPoint {

        @inlinable
        public func translated<Failure: Swift::Error>(
            by vector: Geometry.Vector<2>,
            using relationship: Affine<Geometry.Point<2>, Displacement::Displacement<2, Scalar>, Failure>
        ) throws(Failure) -> Self {
            return Self(
                center: try relationship.translated(center, by: Displacement::Displacement(components: Vector::Vector(vector.components))),
                semiaxes: semiaxes,
                rotation: rotation
            )
        }

        @inlinable
        public func scaled(by factor: Scale<1, Scalar>) -> Self {
            Self(
                center: center,
                semiaxes: .init(major: semiaxes.major * factor, minor: semiaxes.minor * factor),
                rotation: rotation
            )
        }

        @inlinable
        public func rotated(by angle: Angle.Radian.Value<Scalar>) -> Self {
            Self(
                center: center,
                semiaxes: semiaxes,
                rotation: rotation + angle
            )
        }
    }

    extension Geometry where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public static func area(of ellipse: Ellipse) -> Area {
            Scale<1, Scalar>.pi * ellipse.semiaxes.major * ellipse.semiaxes.minor
        }
    }

    extension Geometry where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public static func contains(_ ellipse: Ellipse, point: Point<2>) -> Bool {

            let dx: Scalar = point.x.underlying - ellipse.center.x.underlying
            let dy: Scalar = point.y.underlying - ellipse.center.y.underlying

            let cosR: Scalar = ellipse.rotation.cos.value
            let sinR: Scalar = ellipse.rotation.sin.value
            let localX: Scalar = dx * cosR + dy * sinR
            let localY: Scalar = -dx * sinR + dy * cosR

            let a: Scalar = ellipse.semiaxes.major.underlying
            let b: Scalar = ellipse.semiaxes.minor.underlying
            let aSq: Scalar = a * a
            let bSq: Scalar = b * b
            let one: Scalar = 1
            return (localX * localX) / aSq + (localY * localY) / bSq <= one
        }

        @inlinable
        public static func point(of ellipse: Ellipse, at t: Angle.Radian.Value<Scalar>) -> Point<2> {
            let cosT: Scalar = t.cos.value
            let sinT: Scalar = t.sin.value
            let a: Scalar = ellipse.semiaxes.major.underlying
            let b: Scalar = ellipse.semiaxes.minor.underlying

            let x: Scalar = a * cosT
            let y: Scalar = b * sinT

            let cosR: Scalar = ellipse.rotation.cos.value
            let sinR: Scalar = ellipse.rotation.sin.value

            let cx: Scalar = ellipse.center.x.underlying
            let cy: Scalar = ellipse.center.y.underlying

            return Point(
                x: Geometry<Scalar, Space>.X.quantized(cx + x * cosR - y * sinR),
                y: Geometry<Scalar, Space>.Y.quantized(cy + x * sinR + y * cosR)
            )
        }
    }

    extension Geometry.Ellipse {

        @inlinable
        public init<U, E: Swift::Error>(
            _ other: borrowing Geometry<U, Space>.Ellipse,
            _ transform: (U) throws(E) -> Scalar
        ) throws(E) {
            self.init(
                center: try Geometry<Scalar, Space>.Point<2>(other.center, transform),
                semiaxes: .init(major: try other.semiaxes.major.map(transform), minor: try other.semiaxes.minor.map(transform)),
                rotation: Angle.Radian.Value(_unchecked: try transform(other.rotation.underlying))
            )
        }

        @inlinable
        public func map<Result, E: Swift::Error>(
            _ transform: (Scalar) throws(E) -> Result
        ) throws(E) -> Geometry<Result, Space>.Ellipse {
            .init(
                center: try center.map(transform),
                semiaxes: .init(major: try semiaxes.major.map(transform), minor: try semiaxes.minor.map(transform)),
                rotation: Angle.Radian.Value(_unchecked: try transform(rotation.underlying))
            )
        }
    }

#endif
