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

    extension Geometry {

        public struct Arc {

            public var center: Point<2>

            public var radius: Radius

            public var start: Angle.Radian.Value<Scalar>

            public var end: Angle.Radian.Value<Scalar>

            @inlinable
            public init(
                center: consuming Point<2>,
                radius: consuming Radius,
                start: consuming Angle.Radian.Value<Scalar>,
                end: consuming Angle.Radian.Value<Scalar>
            ) {
                self.center = center
                self.radius = radius
                self.start = start
                self.end = end
            }
        }
    }

    extension Geometry {

        public static var arcBezierSegmentLimit: Int { 4096 }
    }

    extension Geometry.Arc: Sendable where Scalar: Sendable {}
    extension Geometry.Arc: Equatable where Scalar: Equatable {}
    extension Geometry.Arc: Hashable where Scalar: Hashable {}

    #if !hasFeature(Embedded)
        extension Geometry.Arc: Codable where Scalar: Codable {
            private enum CodingKeys: String, CodingKey {
                case center, radius
                case start = "startAngle"
                case end = "endAngle"
            }
        }
    #endif

    extension Geometry.Arc {

        @available(*, deprecated, renamed: "init(center:radius:start:end:)")
        @inlinable
        public init(
            center: consuming Geometry.Point<2>,
            radius: consuming Geometry.Radius,
            startAngle: consuming Angle.Radian.Value<Scalar>,
            endAngle: consuming Angle.Radian.Value<Scalar>
        ) {
            self.init(center: center, radius: radius, start: startAngle, end: endAngle)
        }

        @available(*, deprecated, renamed: "start")
        @inlinable
        public var startAngle: Angle.Radian.Value<Scalar> {
            get { start }
            set { start = newValue }
        }

        @available(*, deprecated, renamed: "end")
        @inlinable
        public var endAngle: Angle.Radian.Value<Scalar> {
            get { end }
            set { end = newValue }
        }
    }

    extension Geometry.Arc where Scalar: BinaryFloatingPoint {

        @available(*, deprecated, renamed: "semicircle(center:radius:start:)")
        @inlinable
        public static func semicircle(
            center: Geometry.Point<2>,
            radius: Geometry.Radius,
            startAngle: Angle.Radian.Value<Scalar>
        ) -> Self {
            semicircle(center: center, radius: radius, start: startAngle)
        }

        @inlinable
        public static func semicircle(
            center: Geometry.Point<2>,
            radius: Geometry.Radius,
            start: Angle.Radian.Value<Scalar> = .zero
        ) -> Self {
            Self(
                center: center,
                radius: radius,
                start: start,
                end: start + .pi.full
            )
        }
    }

    extension Geometry.Arc where Scalar: BinaryFloatingPoint {

        @available(*, deprecated, renamed: "circle(center:radius:)")
        @inlinable
        public static func fullCircle(center: Geometry.Point<2>, radius: Geometry.Radius) -> Self {
            circle(center: center, radius: radius)
        }

        /// The whole circle, as an arc from angle zero once around counterclockwise.
        @inlinable
        public static func circle(center: Geometry.Point<2>, radius: Geometry.Radius) -> Self {
            Self(
                center: center,
                radius: radius,
                start: .zero,
                end: .pi.two
            )
        }

        @available(*, deprecated, renamed: "quadrant(center:radius:start:)")
        @inlinable
        public static func quarterCircle(
            center: Geometry.Point<2>,
            radius: Geometry.Radius,
            startAngle: Angle.Radian.Value<Scalar> = .zero
        ) -> Self {
            quadrant(center: center, radius: radius, start: startAngle)
        }

        /// A quarter of the circle, from `start` a quarter turn counterclockwise.
        @inlinable
        public static func quadrant(
            center: Geometry.Point<2>,
            radius: Geometry.Radius,
            start: Angle.Radian.Value<Scalar> = .zero
        ) -> Self {
            Self(
                center: center,
                radius: radius,
                start: start,
                end: start + .pi.half
            )
        }
    }

    extension Geometry.Arc where Scalar: AdditiveArithmetic & Comparable {

        @inlinable
        public var sweep: Angle.Radian.Value<Scalar> {
            end - start
        }

        @inlinable
        public var isCounterClockwise: Bool {
            sweep.underlying > .zero
        }
    }

    extension Geometry.Arc where Scalar: BinaryFloatingPoint {

        @inlinable
        public var isFullCircle: Bool {
            abs(sweep.underlying) >= Angle.Radian.Value<Scalar>.pi.two.underlying
        }
    }

    extension Geometry.Arc where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @available(*, deprecated, message: "rewrite: point(at: 0)")
        @inlinable
        public var startPoint: Geometry.Point<2> {

            Geometry.Point(
                x: center.x + radius * start.cos,
                y: center.y + radius * start.sin
            )
        }

        @available(*, deprecated, message: "rewrite: point(at: 1)")
        @inlinable
        public var endPoint: Geometry.Point<2> {
            Geometry.Point(
                x: center.x + radius * end.cos,
                y: center.y + radius * end.sin
            )
        }

        @available(*, deprecated, message: "rewrite: point(at: 0.5)")
        @inlinable
        public var midPoint: Geometry.Point<2> {
            let midAngle = (start + end) / 2
            return Geometry.Point(
                x: center.x + radius * midAngle.cos,
                y: center.y + radius * midAngle.sin
            )
        }
    }

    extension Geometry.Arc where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        /// The point a share `t` of the way along the arc: its start at 0, its end at 1, both exactly.
        @inlinable
        public func point(at t: Scale<1, Scalar>) -> Geometry.Point<2> {
            let angle = t.value == 1 ? end : start + t * sweep
            return Geometry.Point(
                x: center.x + radius * angle.cos,
                y: center.y + radius * angle.sin
            )
        }

        @inlinable
        public func tangent(at t: Scale<1, Scalar>) -> Geometry.Vector<2> {
            let angle = start + t * sweep

            let sign: Scalar = sweep.underlying >= 0 ? 1 : -1
            return Geometry.Vector(
                dx: Linear<Scalar, Space>.Dx.quantized(-sign * angle.sin.value),
                dy: Linear<Scalar, Space>.Dy.quantized(sign * angle.cos.value)
            )
        }
    }

    extension Geometry.Arc where Scalar: BinaryFloatingPoint {

        @inlinable
        public var length: Geometry.ArcLength {

            radius * Scale(abs(sweep.underlying))
        }
    }

    extension Geometry.Arc where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public var boundingBox: Geometry.Rectangle { Geometry.bounds(of: self) }
    }

    extension Geometry where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @available(*, deprecated, renamed: "bounds(of:)")
        @inlinable
        public static func boundingBox(of arc: Arc) -> Rectangle {
            bounds(of: arc)
        }

        /// The smallest rectangle that holds the arc.
        @inlinable
        public static func bounds(of arc: Arc) -> Rectangle {
            let cx = arc.center.x.underlying
            let cy = arc.center.y.underlying
            let r = arc.radius.underlying

            if arc.isFullCircle {
                return Rectangle(
                    llx: X.quantized(cx - r),
                    lly: Y.quantized(cy - r),
                    urx: X.quantized(cx + r),
                    ury: Y.quantized(cy + r)
                )
            }

            var minX = min(arc.point(at: 0).x.underlying, arc.point(at: 1).x.underlying)
            var maxX = max(arc.point(at: 0).x.underlying, arc.point(at: 1).x.underlying)
            var minY = min(arc.point(at: 0).y.underlying, arc.point(at: 1).y.underlying)
            var maxY = max(arc.point(at: 0).y.underlying, arc.point(at: 1).y.underlying)

            let start = arc.start.normalized
            let end = arc.end.normalized
            let sweep = arc.sweep.underlying

            func containsAngle(_ angle: Angle.Radian.Value<Scalar>) -> Bool {
                let a = angle.underlying
                let s = start.underlying
                let e = end.underlying
                guard sweep >= 0 else {
                    guard s >= e else { return a <= s || a >= e }
                    return a <= s && a >= e
                }
                guard s <= e else { return a >= s || a <= e }
                return a >= s && a <= e
            }

            if containsAngle(Angle.Radian.Value<Scalar>.zero) {
                maxX = max(maxX, cx + r)
            }

            if containsAngle(Angle.Radian.Value<Scalar>.pi.half) {
                maxY = max(maxY, cy + r)
            }

            if containsAngle(Angle.Radian.Value(_unchecked: Scalar.pi)) {
                minX = min(minX, cx - r)
            }

            if containsAngle(Angle.Radian.Value(_unchecked: Scalar.pi * 1.5)) {
                minY = min(minY, cy - r)
            }

            return Rectangle(
                llx: X.quantized(minX),
                lly: Y.quantized(minY),
                urx: X.quantized(maxX),
                ury: Y.quantized(maxY)
            )
        }
    }

    extension Geometry.Arc where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public func contains(_ point: Geometry.Point<2>) -> Bool {

            let dist = center.distance(to: point)
            guard abs(dist.underlying - radius.underlying) < Scalar.ulpOfOne * 100 else { return false }

            let dx = point.x - center.x
            let dy = point.y - center.y
            let pointAngle: Angle.Radian.Value<Scalar> = Angle.Radian.Value.atan2(y: dy, x: dx)

            return angleIsInArc(pointAngle)
        }

        @inlinable
        func angleIsInArc(_ angle: Angle.Radian.Value<Scalar>) -> Bool {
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

    extension Array {

        @inlinable
        public init<Scalar: BinaryFloatingPoint & Numeric.Transcendental, Space>(
            arc: Geometry<Scalar, Space>.Arc
        ) where Element == Geometry<Scalar, Space>.Bezier {
            let sweepRaw = arc.sweep.underlying
            guard abs(sweepRaw) > 0 else {
                self = []
                return
            }

            let maxAngle = Scalar.pi / 2

            let segmentDemand = (abs(sweepRaw) / maxAngle).rounded(.up)
            guard arc.start.underlying.isFinite,
                arc.end.underlying.isFinite,
                sweepRaw.isFinite,
                segmentDemand <= Scalar(Geometry<Scalar, Space>.arcBezierSegmentLimit)
            else {
                self = []
                return
            }

            let segmentCount = Int(segmentDemand)
            let segmentAngle = sweepRaw / Scalar(segmentCount)

            var beziers: [Geometry<Scalar, Space>.Bezier] = []
            beziers.reserveCapacity(segmentCount)

            var currentAngle = arc.start

            for _ in 0..<segmentCount {
                let nextAngle: Angle.Radian.Value<Scalar> = currentAngle + Angle.Radian.Value(_unchecked: segmentAngle)

                let bezier = Self.arcSegmentToBezier(
                    arc: arc,
                    from: currentAngle,
                    to: nextAngle
                )
                beziers.append(bezier)

                currentAngle = nextAngle
            }

            self = beziers
        }

        @inlinable
        static func arcSegmentToBezier<
            Scalar: BinaryFloatingPoint & Numeric.Transcendental,
            Space
        >(
            arc: Geometry<Scalar, Space>.Arc,
            from start: Angle.Radian.Value<Scalar>,
            to end: Angle.Radian.Value<Scalar>
        ) -> Geometry<Scalar, Space>.Bezier where Element == Geometry<Scalar, Space>.Bezier {
            let sweepRaw = (end - start).underlying
            let halfSweepRaw = sweepRaw / 2

            let halfAngle = Angle.Radian.Value<Scalar>(_unchecked: halfSweepRaw / 2)
            let k = Scalar(4.0 / 3.0) * halfAngle.tan.value

            let cx = arc.center.x.underlying
            let cy = arc.center.y.underlying
            let r = arc.radius.underlying

            let cosStart = start.cos.value
            let sinStart = start.sin.value
            let cosEnd = end.cos.value
            let sinEnd = end.sin.value

            let p0x = cx + r * cosStart
            let p0y = cy + r * sinStart
            let p3x = cx + r * cosEnd
            let p3y = cy + r * sinEnd

            let t0x = -sinStart
            let t0y = cosStart
            let t1x = -sinEnd
            let t1y = cosEnd

            let p1x = p0x + k * r * t0x
            let p1y = p0y + k * r * t0y
            let p2x = p3x - k * r * t1x
            let p2y = p3y - k * r * t1y

            let p0 = Geometry<Scalar, Space>.Point(
                x: Geometry<Scalar, Space>.X.quantized(p0x),
                y: Geometry<Scalar, Space>.Y.quantized(p0y)
            )
            let p1 = Geometry<Scalar, Space>.Point(
                x: Geometry<Scalar, Space>.X.quantized(p1x),
                y: Geometry<Scalar, Space>.Y.quantized(p1y)
            )
            let p2 = Geometry<Scalar, Space>.Point(
                x: Geometry<Scalar, Space>.X.quantized(p2x),
                y: Geometry<Scalar, Space>.Y.quantized(p2y)
            )
            let p3 = Geometry<Scalar, Space>.Point(
                x: Geometry<Scalar, Space>.X.quantized(p3x),
                y: Geometry<Scalar, Space>.Y.quantized(p3y)
            )

            return .cubic(
                from: p0,
                control1: p1,
                control2: p2,
                to: p3
            )
        }
    }

    extension Geometry.Arc where Scalar: BinaryFloatingPoint {

        @inlinable
        public func translated<Failure: Swift::Error>(
            by vector: Geometry.Vector<2>,
            using relationship: Affine<Geometry.Point<2>, Displacement::Displacement<2, Scalar>, Failure>
        ) throws(Failure) -> Self {
            return Self(
                center: try relationship.translated(center, by: Displacement::Displacement(components: Vector::Vector(vector.components))),
                radius: radius,
                start: start,
                end: end
            )
        }

        @inlinable
        public func scaled(by factor: Scale<1, Scalar>) -> Self {
            Self(
                center: center,
                radius: radius * factor,
                start: start,
                end: end
            )
        }

        @inlinable
        public var reversed: Self {
            Self(center: center, radius: radius, start: end, end: start)
        }
    }

    extension Geometry.Arc {

        @inlinable
        public init<U, E: Swift::Error>(
            _ other: borrowing Geometry<U, Space>.Arc,
            _ transform: (U) throws(E) -> Scalar
        ) throws(E) {
            self.init(
                center: try Geometry<Scalar, Space>.Point<2>(other.center, transform),
                radius: try other.radius.map(transform),
                start: Angle.Radian.Value(_unchecked: try transform(other.start.underlying)),
                end: Angle.Radian.Value(_unchecked: try transform(other.end.underlying))
            )
        }

        @inlinable
        public func map<Result, E: Swift::Error>(
            _ transform: (Scalar) throws(E) -> Result
        ) throws(E) -> Geometry<Result, Space>.Arc {
            .init(
                center: try center.map(transform),
                radius: try radius.map(transform),
                start: Angle.Radian.Value(_unchecked: try transform(start.underlying)),
                end: Angle.Radian.Value(_unchecked: try transform(end.underlying))
            )
        }
    }

    extension Geometry.Arc where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public func transformed<Target>(
            by map: Matrix::Matrix<2, 3, Scalar>,
            to space: Target.Type
        ) -> Geometry<Scalar, Target>.Ellipse.Arc {
            Geometry.Ellipse.Arc(self).transformed(by: map, to: space)
        }

        @inlinable
        public func transformed(by map: Matrix::Matrix<2, 3, Scalar>) -> Geometry.Ellipse.Arc {
            transformed(by: map, to: Space.self)
        }
    }

#endif
