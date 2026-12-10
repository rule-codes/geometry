#if Affine
    import Matrix
    import Affine
    import Displacement
    import Point
    import Vector
    public import Tagged
    public import Scale
    public import Angle
    import Trigonometry
    public import Space
    import Linear
    public import Numeric
    public import Ellipse
    public import Magnitude
    public import Cardinal
    public import Bezier
    import Ball
    import Direction
    public import Arc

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
            let r = arc.radius.value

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

    extension Array {

        @inlinable
        public init<Scalar: FloatingPoint, Space>(
            subdividing bezier: Geometry<Scalar, Space>.Bezier,
            into count: Cardinal
        ) where Element == Geometry<Scalar, Space>.Point<2> {
            self = bezier.subdivide(into: count)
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
            let a = arc.semiaxes.major.value
            let b = arc.semiaxes.minor.value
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

#endif
