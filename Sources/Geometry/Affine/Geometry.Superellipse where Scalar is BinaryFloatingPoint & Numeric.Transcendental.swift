#if Affine
    public import Magnitude
    public import Numeric
    public import Vector

    extension Geometry.Superellipse where Scalar: BinaryFloatingPoint & Numeric.Transcendental & Magnitude::Magnitude.Scalar {

        @inlinable
        @inline(__always)
        public static func height(_ inward: Scalar, thickness: Scalar, rim: Scalar, exponent: Scalar) -> Scalar {
            guard inward > 0, thickness > 0 else { return 0 }
            guard rim > 0, inward < rim else { return thickness }
            let p = Geometry.Region.Sample.exponent(exponent)
            let v = Scalar(1) - inward / rim
            if p == 2 { return thickness * (Scalar(1) - v * v).squareRoot() }
            return thickness * Scalar._pow(Swift.max(Scalar(1) - Scalar._pow(v, p), 0), 1 / p)
        }

        @inlinable
        @inline(__always)
        public static func slope(_ inward: Scalar, thickness: Scalar, rim: Scalar, exponent: Scalar) -> Scalar {
            guard thickness > 0, rim > 0, inward < rim else { return 0 }
            guard inward > 0 else { return .infinity }
            let p = Geometry.Region.Sample.exponent(exponent)
            let v = Scalar(1) - inward / rim
            let power = Scalar._pow(v, p)
            let tiny: Scalar = 1e-12
            let share = inward / rim
            let rest = Swift.max(share < Scalar.ulpOfOne.squareRoot() ? p * share : Scalar(1) - power, tiny)
            return thickness / rim * power / Swift.max(v, tiny) * Scalar._pow(rest, 1 / p - Scalar(1))
        }

        @inlinable
        @inline(__always)
        public static func normal(slope s: Scalar, _ gx: Scalar, _ gy: Scalar) -> Vector<3, Scalar> {
            guard s.isFinite else {
                let length = (gx * gx + gy * gy).squareRoot()
                guard length > 0 else { return Vector([0, 0, 1]) }
                return Vector([gx / length, -gy / length, 0])
            }
            let x = s * gx
            let y = -s * gy
            let length = (x * x + y * y + Scalar(1)).squareRoot()
            return Vector([x / length, y / length, 1 / length])
        }
    }
#endif
