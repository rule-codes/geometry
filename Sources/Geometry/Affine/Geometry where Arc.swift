#if Affine
    public import Matrix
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
    import Ellipse

    extension Geometry where Scalar: BinaryFloatingPoint & Magnitude::Magnitude.Scalar {

        public typealias Arc = Arc::Arc<Point<2>, Scalar, Scalar>
    }

    extension Geometry {

        public static var arcBezierSegmentLimit: Int { 4096 }
    }

    extension Geometry where Scalar: BinaryFloatingPoint & Numeric.Transcendental & Magnitude::Magnitude.Scalar {

        @inlinable
        public static func bounds(of arc: Arc) -> Rectangle {
            let cx = arc.center.x.underlying
            let cy = arc.center.y.underlying
            let r = arc.radius.value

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

    extension Geometry where Scalar: BinaryFloatingPoint & Numeric.Transcendental & Magnitude::Magnitude.Scalar {

        @inlinable
        static func arcPieces(sweep: Scalar, start: Scalar, end: Scalar) -> (count: Int, angle: Scalar)? {
            guard sweep.magnitude > 0 else { return nil }
            let demand = (sweep.magnitude / (Scalar.pi / 2)).rounded(.up)
            guard start.isFinite, end.isFinite, sweep.isFinite, demand <= Scalar(arcBezierSegmentLimit), let count = Int(exactly: demand)
            else { return nil }
            return (count, sweep / Scalar(count))
        }

        @inlinable
        static func arcCorners(
            _ arc: Geometry<Scalar, Space>.Arc,
            from start: Angle.Radian.Value<Scalar>,
            to end: Angle.Radian.Value<Scalar>
        ) -> (Point<2>, Point<2>, Point<2>, Point<2>) {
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

            return (p0, p1, p2, p3)
        }

        @inlinable
        static func ellipticalArcCorners(
            _ arc: Geometry<Scalar, Space>.Ellipse.Arc,
            from start: Angle.Radian.Value<Scalar>,
            to end: Angle.Radian.Value<Scalar>
        ) -> (Point<2>, Point<2>, Point<2>, Point<2>) {
            let sweepRaw = (end - start).underlying
            let halfSweepRaw = sweepRaw / 2

            let k = Scalar(4.0 / 3.0) * Scalar._tan(halfSweepRaw / 2)

            let cx = arc.center.x.underlying
            let cy = arc.center.y.underlying
            let a = arc.semiaxes.major.value
            let b = arc.semiaxes.minor.value
            let phi = arc.orientation.angle.underlying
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

            return (p0, p1, p2, p3)
        }
    }
#endif
