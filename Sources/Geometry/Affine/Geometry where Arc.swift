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

#endif
