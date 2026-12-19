#if Affine
    public import Rotation
    public import Angle

    extension Rotation where N == 2 {

        @inlinable
        public var angle: Angle.Radian.Value<Scalar> {
            var total: Scalar = 0
            for plane in planes {
                total += plane.first.underlying < plane.second.underlying ? plane.angle.underlying : -plane.angle.underlying
            }
            return Angle.Radian.Value(_unchecked: total)
        }
    }

#endif
