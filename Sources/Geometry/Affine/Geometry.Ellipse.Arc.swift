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
    public import Cardinal

    extension Geometry.Ellipse {

        public struct Arc {

            public var center: Geometry.Point<2>

            public var semiaxes: Geometry.Ellipse.Semiaxes

            public var rotation: Angle.Radian.Value<Scalar>

            public var start: Angle.Radian.Value<Scalar>

            public var end: Angle.Radian.Value<Scalar>

            @inlinable
            public init(
                center: consuming Geometry.Point<2>,
                semiaxes: consuming Geometry.Ellipse.Semiaxes,
                rotation: consuming Angle.Radian.Value<Scalar>,
                start: consuming Angle.Radian.Value<Scalar>,
                end: consuming Angle.Radian.Value<Scalar>
            ) {
                self.center = center
                self.semiaxes = semiaxes
                self.rotation = rotation
                self.start = start
                self.end = end
            }
        }
    }

    extension Geometry.Ellipse.Arc: Sendable where Scalar: Sendable {}
    extension Geometry.Ellipse.Arc: Equatable where Scalar: Equatable {}
    extension Geometry.Ellipse.Arc: Hashable where Scalar: Hashable {}

    #if !hasFeature(Embedded)
        extension Geometry.Ellipse.Arc {
            private enum CodingKeys: String, CodingKey {
                case center
                case major = "semiMajor"
                case minor = "semiMinor"
                case rotation
                case start = "startAngle"
                case end = "endAngle"
            }
        }

        extension Geometry.Ellipse.Arc: Codable where Scalar: Codable {
            public func encode(to encoder: any Encoder) throws {
                var container = encoder.container(keyedBy: CodingKeys.self)
                try container.encode(center, forKey: .center)
                try container.encode(semiaxes.major, forKey: .major)
                try container.encode(semiaxes.minor, forKey: .minor)
                try container.encode(rotation, forKey: .rotation)
                try container.encode(start, forKey: .start)
                try container.encode(end, forKey: .end)
            }

            public init(from decoder: any Decoder) throws {
                let container = try decoder.container(keyedBy: CodingKeys.self)
                self.init(
                    center: try container.decode(Geometry.Point<2>.self, forKey: .center),
                    semiaxes: Geometry.Ellipse.Semiaxes(
                        major: try container.decode(Geometry.Length.self, forKey: .major),
                        minor: try container.decode(Geometry.Length.self, forKey: .minor)
                    ),
                    rotation: try container.decode(Angle.Radian.Value<Scalar>.self, forKey: .rotation),
                    start: try container.decode(Angle.Radian.Value<Scalar>.self, forKey: .start),
                    end: try container.decode(Angle.Radian.Value<Scalar>.self, forKey: .end)
                )
            }
        }
    #endif

    extension Geometry.Ellipse.Arc {

        @available(
            *,
            deprecated,
            message: "rewrite: init(center: $0, semiaxes: .init(major: $1, minor: $2), rotation: $3, start: $4, end: $5)"
        )
        @inlinable
        public init(
            center: consuming Geometry.Point<2>,
            semimajor: consuming Geometry.Length,
            semiminor: consuming Geometry.Length,
            rotation: consuming Angle.Radian.Value<Scalar>,
            start: consuming Angle.Radian.Value<Scalar>,
            end: consuming Angle.Radian.Value<Scalar>
        ) {
            self.init(
                center: center,
                semiaxes: Geometry.Ellipse.Semiaxes(major: semimajor, minor: semiminor),
                rotation: rotation,
                start: start,
                end: end
            )
        }

        @available(
            *,
            deprecated,
            message: "rewrite: init(center: $0, semiaxes: .init(major: $1, minor: $2), rotation: $3, start: $4, end: $5)"
        )
        @inlinable
        public init(
            center: consuming Geometry.Point<2>,
            semiMajor: consuming Geometry.Length,
            semiMinor: consuming Geometry.Length,
            rotation: consuming Angle.Radian.Value<Scalar>,
            startAngle: consuming Angle.Radian.Value<Scalar>,
            endAngle: consuming Angle.Radian.Value<Scalar>
        ) {
            self.init(
                center: center,
                semiaxes: Geometry.Ellipse.Semiaxes(major: semiMajor, minor: semiMinor),
                rotation: rotation,
                start: startAngle,
                end: endAngle
            )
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

    extension Geometry.Ellipse.Arc where Scalar: AdditiveArithmetic & Comparable {

        @inlinable
        public var sweep: Angle.Radian.Value<Scalar> {
            end - start
        }

        @inlinable
        public var isCounterClockwise: Bool {
            sweep.underlying > .zero
        }
    }

    extension Geometry.Ellipse.Arc where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public var isFullEllipse: Bool {
            abs(sweep.underlying) >= Angle.Radian.Value<Scalar>.pi.two.underlying
        }
    }

    extension Geometry.Ellipse.Arc where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @available(*, deprecated, message: "rewrite: point(at: 0)")
        @inlinable
        public var startPoint: Geometry.Point<2> {
            point(at: Scale(0))
        }

        @available(*, deprecated, message: "rewrite: point(at: 1)")
        @inlinable
        public var endPoint: Geometry.Point<2> {
            point(at: Scale(1))
        }

        @available(*, deprecated, message: "rewrite: point(at: 0.5)")
        @inlinable
        public var midPoint: Geometry.Point<2> {
            point(at: Scale(0.5))
        }
    }

    extension Geometry.Ellipse.Arc where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public func point(at t: Scale<1, Scalar>) -> Geometry.Point<2> {
            let angle = start + t * sweep
            return pointAtAngle(angle)
        }

        @inlinable
        func pointAtAngle(_ angle: Angle.Radian.Value<Scalar>) -> Geometry.Point<2> {
            let cosT = angle.cos
            let sinT = angle.sin

            let a = semiaxes.major.underlying
            let b = semiaxes.minor.underlying
            let x = a * cosT.value
            let y = b * sinT.value

            let cosR = rotation.cos
            let sinR = rotation.sin

            return Geometry.Point(
                x: center.x + Geometry.Width.quantized(x * cosR.value - y * sinR.value),
                y: center.y + Geometry.Height.quantized(x * sinR.value + y * cosR.value)
            )
        }

        @inlinable
        public func tangent(at t: Scale<1, Scalar>) -> Geometry.Vector<2> {
            let angle = start + t * sweep
            let cosT = angle.cos
            let sinT = angle.sin

            let a = semiaxes.major.underlying
            let b = semiaxes.minor.underlying
            let dx = -a * sinT.value
            let dy = b * cosT.value

            let cosR = rotation.cos
            let sinR = rotation.sin

            let sign: Scalar = sweep.underlying >= 0 ? 1 : -1

            return Geometry.Vector(
                dx: Geometry.Dx.quantized(sign * (dx * cosR.value - dy * sinR.value)),
                dy: Geometry.Dy.quantized(sign * (dx * sinR.value + dy * cosR.value))
            )
        }
    }

    extension Geometry.Ellipse.Arc where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @available(*, deprecated, message: "rewrite: length(segments: Cardinal(UInt(clamping: $0)))")
        @_disfavoredOverload
        @inlinable
        public func length(segments: Int) -> Geometry.ArcLength {
            length(segments: Cardinal(UInt(clamping: segments)))
        }

        /// The length of the polyline through `segments` + 1 evenly spaced points of the arc; zero for zero
        /// segments.
        @inlinable
        public func length(segments count: Cardinal = 100) -> Geometry.ArcLength {
            let segments = Int(bitPattern: count)
            guard segments > 0 else { return .zero }

            var total: Geometry.ArcLength = .zero
            var prev = point(at: 0)

            (1...segments).forEach { i in
                let t = Scale<1, Scalar>(Scalar(i) / Scalar(segments))
                let current = point(at: t)
                total += prev.distance(to: current)
                prev = current
            }

            return total
        }
    }

    extension Geometry.Ellipse.Arc where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public var boundingBox: Geometry.Rectangle {

            if isFullEllipse {
                return Geometry.Ellipse(
                    center: center,
                    semiaxes: semiaxes,
                    rotation: rotation
                ).boundingBox
            }

            let p0 = point(at: 0)
            let p1 = point(at: 1)

            var minX = min(p0.x.underlying, p1.x.underlying)
            var maxX = max(p0.x.underlying, p1.x.underlying)
            var minY = min(p0.y.underlying, p1.y.underlying)
            var maxY = max(p0.y.underlying, p1.y.underlying)

            let a = semiaxes.major.underlying
            let b = semiaxes.minor.underlying
            let phi = rotation.underlying

            let tanPhi = Scalar._tan(phi)
            let xExtremaAngle = Scalar._atan2(-b * tanPhi, a)

            let yExtremaAngle = Scalar._atan2(b, a * tanPhi)

            for baseAngle in [xExtremaAngle, xExtremaAngle + .pi, yExtremaAngle, yExtremaAngle + .pi] {
                if containsAngle(Angle.Radian.Value(_unchecked: baseAngle)) {
                    let pt = pointAtAngle(Angle.Radian.Value(_unchecked: baseAngle))
                    minX = min(minX, pt.x.underlying)
                    maxX = max(maxX, pt.x.underlying)
                    minY = min(minY, pt.y.underlying)
                    maxY = max(maxY, pt.y.underlying)
                }
            }

            return Geometry.Rectangle(
                llx: Geometry.X.quantized(minX),
                lly: Geometry.Y.quantized(minY),
                urx: Geometry.X.quantized(maxX),
                ury: Geometry.Y.quantized(maxY)
            )
        }

        @inlinable
        func containsAngle(_ angle: Angle.Radian.Value<Scalar>) -> Bool {
            let a = angle.underlying
            let s = start.underlying
            let e = end.underlying
            let sweepVal = sweep.underlying

            let twoPi = Scalar.pi * 2
            let normA = a - (a / twoPi).rounded(.down) * twoPi
            let normS = s - (s / twoPi).rounded(.down) * twoPi
            let normE = e - (e / twoPi).rounded(.down) * twoPi

            guard sweepVal >= 0 else {
                guard normS >= normE else { return normA <= normS || normA >= normE }
                return normA <= normS && normA >= normE
            }
            guard normS <= normE else { return normA >= normS || normA <= normE }
            return normA >= normS && normA <= normE
        }
    }

    extension Geometry.Ellipse.Arc where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public func contains(_ point: Geometry.Point<2>) -> Bool {

            let dx = point.x.underlying - center.x.underlying
            let dy = point.y.underlying - center.y.underlying

            let cosR = rotation.cos.value
            let sinR = rotation.sin.value
            let localX = dx * cosR + dy * sinR
            let localY = -dx * sinR + dy * cosR

            let a = semiaxes.major.underlying
            let b = semiaxes.minor.underlying
            let aSq: Scalar = a * a
            let bSq: Scalar = b * b
            let xTerm: Scalar = (localX * localX) / aSq
            let yTerm: Scalar = (localY * localY) / bSq
            let ellipseVal: Scalar = xTerm + yTerm

            let tolerance: Scalar = Scalar.ulpOfOne * 1000
            guard abs(ellipseVal - 1) < tolerance else { return false }

            let pointAngle = Angle.Radian.Value(_unchecked: Scalar._atan2(localY / b, localX / a))
            return containsAngle(pointAngle)
        }
    }

    extension Geometry.Ellipse.Arc where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public init?(
            from start: Geometry.Point<2>,
            to end: Geometry.Point<2>,
            rx: Geometry.Length,
            ry: Geometry.Length,
            xAxisRotation: Angle.Radian.Value<Scalar>,
            extent: Geometry.Ellipse.Arc.Extent,
            direction: Geometry.Ellipse.Arc.Direction
        ) {

            let x1 = start.x.underlying
            let y1 = start.y.underlying
            let x2 = end.x.underlying
            let y2 = end.y.underlying

            if x1 == x2 && y1 == y2 { return nil }

            var rxVal = abs(rx.underlying)
            var ryVal = abs(ry.underlying)

            if rxVal == 0 || ryVal == 0 { return nil }

            let phi = xAxisRotation.underlying
            let cosPhi = Scalar._cos(phi)
            let sinPhi = Scalar._sin(phi)

            let dx = (x1 - x2) / 2
            let dy = (y1 - y2) / 2
            let x1Prime = cosPhi * dx + sinPhi * dy
            let y1Prime = -sinPhi * dx + cosPhi * dy

            let rxSqInit: Scalar = rxVal * rxVal
            let rySqInit: Scalar = ryVal * ryVal
            let lambdaX: Scalar = (x1Prime * x1Prime) / rxSqInit
            let lambdaY: Scalar = (y1Prime * y1Prime) / rySqInit
            let lambda: Scalar = lambdaX + lambdaY
            if lambda > 1 {
                let sqrtLambda = Scalar._sqrt(lambda)
                rxVal *= sqrtLambda
                ryVal *= sqrtLambda
            }

            let rxSq: Scalar = rxVal * rxVal
            let rySq: Scalar = ryVal * ryVal
            let x1PrimeSq: Scalar = x1Prime * x1Prime
            let y1PrimeSq: Scalar = y1Prime * y1Prime

            let sqNumerator: Scalar = rxSq * rySq - rxSq * y1PrimeSq - rySq * x1PrimeSq
            let sqDenominator: Scalar = rxSq * y1PrimeSq + rySq * x1PrimeSq
            var sq: Scalar = sqNumerator / sqDenominator
            sq = max(0, sq)
            var sqrtVal: Scalar = Scalar._sqrt(sq)

            if (extent == .major) == (direction == .positive) {
                sqrtVal = -sqrtVal
            }

            let cxPrime: Scalar = sqrtVal * rxVal * y1Prime / ryVal
            let cyPrime: Scalar = sqrtVal * ryVal * x1Prime / rxVal * (-1)

            let midX = (x1 + x2) / 2
            let midY = (y1 + y2) / 2
            let cx = cosPhi * cxPrime - sinPhi * cyPrime + midX
            let cy = sinPhi * cxPrime + cosPhi * cyPrime + midY

            let ux: Scalar = 1
            let uy: Scalar = 0
            let vx = (x1Prime - cxPrime) / rxVal
            let vy = (y1Prime - cyPrime) / ryVal

            let startAngleVal = Self.angleBetween(ux: ux, uy: uy, vx: vx, vy: vy)

            let wx = (-x1Prime - cxPrime) / rxVal
            let wy = (-y1Prime - cyPrime) / ryVal

            var dTheta = Self.angleBetween(ux: vx, uy: vy, vx: wx, vy: wy)

            if direction == .negative && dTheta > 0 {
                dTheta -= Scalar.pi * 2
            } else if direction == .positive && dTheta < 0 {
                dTheta += Scalar.pi * 2
            }

            let endAngleVal: Scalar = startAngleVal + dTheta
            self.init(
                center: Geometry.Point(x: Geometry.X.quantized(cx), y: Geometry.Y.quantized(cy)),
                semiaxes: .init(major: Geometry.Length.quantized(rxVal), minor: Geometry.Length.quantized(ryVal)),
                rotation: xAxisRotation,
                start: Angle.Radian.Value(_unchecked: startAngleVal),
                end: Angle.Radian.Value(_unchecked: endAngleVal)
            )
        }

        @inlinable
        static func angleBetween(ux: Scalar, uy: Scalar, vx: Scalar, vy: Scalar) -> Scalar {
            let dot = ux * vx + uy * vy
            let lenU = Scalar._sqrt(ux * ux + uy * uy)
            let lenV = Scalar._sqrt(vx * vx + vy * vy)
            var cosAngle = dot / (lenU * lenV)

            cosAngle = max(-1, min(1, cosAngle))
            let angle = Scalar._acos(cosAngle)

            let cross = ux * vy - uy * vx
            return cross >= 0 ? angle : -angle
        }
    }

    extension Array {

        @inlinable
        public init<Scalar: BinaryFloatingPoint & Numeric.Transcendental, Space>(
            ellipticalArc arc: Geometry<Scalar, Space>.Ellipse.Arc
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

                let bezier = Self.ellipticalArcSegmentToBezier(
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
        static func ellipticalArcSegmentToBezier<
            Scalar: BinaryFloatingPoint & Numeric.Transcendental,
            Space
        >(
            arc: Geometry<Scalar, Space>.Ellipse.Arc,
            from start: Angle.Radian.Value<Scalar>,
            to end: Angle.Radian.Value<Scalar>
        ) -> Geometry<Scalar, Space>.Bezier where Element == Geometry<Scalar, Space>.Bezier {
            let sweepRaw = (end - start).underlying
            let halfSweepRaw = sweepRaw / 2

            let k = Scalar(4.0 / 3.0) * Scalar._tan(halfSweepRaw / 2)

            let cx = arc.center.x.underlying
            let cy = arc.center.y.underlying
            let a = arc.semiaxes.major.underlying
            let b = arc.semiaxes.minor.underlying
            let phi = arc.rotation.underlying
            let cosPhi = Scalar._cos(phi)
            let sinPhi = Scalar._sin(phi)

            let cosStart = Scalar._cos(start.underlying)
            let sinStart = Scalar._sin(start.underlying)
            let cosEnd = Scalar._cos(end.underlying)
            let sinEnd = Scalar._sin(end.underlying)

            let ux0 = a * cosStart
            let uy0 = b * sinStart
            let p0x = cx + ux0 * cosPhi - uy0 * sinPhi
            let p0y = cy + ux0 * sinPhi + uy0 * cosPhi

            let ux3 = a * cosEnd
            let uy3 = b * sinEnd
            let p3x = cx + ux3 * cosPhi - uy3 * sinPhi
            let p3y = cy + ux3 * sinPhi + uy3 * cosPhi

            let t0x = -a * sinStart
            let t0y = b * cosStart
            let t1x = -a * sinEnd
            let t1y = b * cosEnd

            let rt0x = t0x * cosPhi - t0y * sinPhi
            let rt0y = t0x * sinPhi + t0y * cosPhi
            let rt1x = t1x * cosPhi - t1y * sinPhi
            let rt1y = t1x * sinPhi + t1y * cosPhi

            let p1x = p0x + k * rt0x
            let p1y = p0y + k * rt0y
            let p2x = p3x - k * rt1x
            let p2y = p3y - k * rt1y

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

    extension Geometry.Ellipse.Arc where Scalar: FloatingPoint {

        @inlinable
        public func translated<Failure: Swift::Error>(
            by vector: Geometry.Vector<2>,
            using relationship: Affine<Geometry.Point<2>, Displacement::Displacement<2, Scalar>, Failure>
        ) throws(Failure) -> Self {
            return Self(
                center: try relationship.translated(center, by: Displacement::Displacement(components: Vector::Vector(vector.components))),
                semiaxes: semiaxes,
                rotation: rotation,
                start: start,
                end: end
            )
        }

        @inlinable
        public func scaled(by factor: Scale<1, Scalar>) -> Self {
            Self(
                center: center,
                semiaxes: .init(major: semiaxes.major * factor, minor: semiaxes.minor * factor),
                rotation: rotation,
                start: start,
                end: end
            )
        }

        @inlinable
        public var reversed: Self {
            Self(
                center: center,
                semiaxes: semiaxes,
                rotation: rotation,
                start: end,
                end: start
            )
        }
    }

    extension Geometry.Ellipse.Arc {

        @inlinable
        public init<U, E: Swift::Error>(
            _ other: borrowing Geometry<U, Space>.Ellipse.Arc,
            _ transform: (U) throws(E) -> Scalar
        ) throws(E) {
            self.init(
                center: try Geometry<Scalar, Space>.Point<2>(other.center, transform),
                semiaxes: .init(major: try other.semiaxes.major.map(transform), minor: try other.semiaxes.minor.map(transform)),
                rotation: Angle.Radian.Value(_unchecked: try transform(other.rotation.underlying)),
                start: Angle.Radian.Value(_unchecked: try transform(other.start.underlying)),
                end: Angle.Radian.Value(_unchecked: try transform(other.end.underlying))
            )
        }

        @inlinable
        public func map<Result, E: Swift::Error>(
            _ transform: (Scalar) throws(E) -> Result
        ) throws(E) -> Geometry<Result, Space>.Ellipse.Arc {
            .init(
                center: try center.map(transform),
                semiaxes: .init(major: try semiaxes.major.map(transform), minor: try semiaxes.minor.map(transform)),
                rotation: Angle.Radian.Value(_unchecked: try transform(rotation.underlying)),
                start: Angle.Radian.Value(_unchecked: try transform(start.underlying)),
                end: Angle.Radian.Value(_unchecked: try transform(end.underlying))
            )
        }
    }

    extension Geometry.Ellipse.Arc where Scalar: BinaryFloatingPoint {

        @inlinable
        public init(_ arc: Geometry.Arc) {
            self.init(
                center: arc.center,
                semiaxes: .init(major: arc.radius, minor: arc.radius),
                rotation: .zero,
                start: arc.start,
                end: arc.end
            )
        }
    }

    extension Geometry.Ellipse.Arc where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        /// The image of the two semi-axis vectors is split as rotation(outer) · diagonal(q + r, q − r) · rotation(inner).
        @inlinable
        public func transformed<Target>(
            by map: Matrix::Matrix<2, 3, Scalar>,
            to space: Target.Type
        ) -> Geometry<Scalar, Target>.Ellipse.Arc {
            let frame = self.frame
            let axes = Matrix::Matrix<2, 2, Scalar>(
                rows: [[frame.major.x, frame.minor.x], [frame.major.y, frame.minor.y]]
            )
            let image = map.linear.multiplied(by: axes)
            let e = (image[0, 0] + image[1, 1]) / 2
            let f = (image[0, 0] - image[1, 1]) / 2
            let g = (image[1, 0] + image[0, 1]) / 2
            let h = (image[1, 0] - image[0, 1]) / 2
            let q = (e * e + h * h).squareRoot()
            let r = (f * f + g * g).squareRoot()
            let first = Scalar.atan2(g, f)
            let second = Scalar.atan2(h, e)
            let inner = (second - first) / 2
            let outer = (second + first) / 2
            let minor = q - r
            let sense: Scalar = minor < 0 ? -1 : 1
            return Geometry<Scalar, Target>.Ellipse.Arc(
                center: center.transformed(by: map, to: space),
                semiaxes: .init(major: Geometry<Scalar, Target>.Length.quantized(q + r), minor: Geometry<Scalar, Target>.Length.quantized(abs(minor))),
                rotation: Angle.Radian.Value(_unchecked: outer),
                start: Angle.Radian.Value(_unchecked: sense * (start.underlying + inner)),
                end: Angle.Radian.Value(_unchecked: sense * (end.underlying + inner))
            )
        }

        @inlinable
        public func transformed(by map: Matrix::Matrix<2, 3, Scalar>) -> Self {
            transformed(by: map, to: Space.self)
        }
    }

    extension Geometry.Ellipse.Arc where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        /// The centre and the two semi-axis vectors: the point at angle t is `center + major · cos t + minor · sin t`.
        @inlinable
        var frame: (center: (x: Scalar, y: Scalar), major: (x: Scalar, y: Scalar), minor: (x: Scalar, y: Scalar)) {
            let cosine = Scalar.cos(rotation.underlying)
            let sine = Scalar.sin(rotation.underlying)
            let a = semiaxes.major.underlying
            let b = semiaxes.minor.underlying
            return ((center[0], center[1]), (a * cosine, a * sine), (-b * sine, b * cosine))
        }

        /// How many quarter turns the sweep starts, or `nil` where conversion to Bézier curves gives no segments.
        @inlinable
        var quarters: Int? {
            let sweep = self.sweep.underlying
            guard start.underlying.isFinite, end.underlying.isFinite, sweep.isFinite, sweep != 0
            else { return nil }
            let demand = (abs(sweep) / (Scalar.pi / 2)).rounded(.up)
            guard demand <= Scalar(Geometry.arcBezierSegmentLimit) else { return nil }
            return Int(demand)
        }

        /// How many equal steps keep every chord within `tolerance` of the arc, at most 65536.
        ///
        /// A chord of a quarter turn is already within a tolerance as long as the radius.
        @inlinable
        func steps(tolerance: Scalar) -> Int? {
            guard let quarters else { return nil }
            let radius = max(abs(semiaxes.major.underlying), abs(semiaxes.minor.underlying))
            guard radius.isFinite else { return nil }
            guard tolerance < radius else { return quarters }
            let step = 2 * Scalar.acos(1 - tolerance / radius)
            let demand = (abs(sweep.underlying) / step).rounded(.up)
            guard demand < 65536 else { return 65536 }
            return max(Int(demand), quarters)
        }
    }

#endif
