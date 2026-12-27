#if Affine
    public import Angle

    extension Geometry where Scalar: BinaryFloatingPoint {

        @usableFromInline
        struct Passage {

            @usableFromInline let isWhole: Bool
            @usableFromInline let low: Scalar
            @usableFromInline let high: Scalar

            @inlinable
            init(_ sweep: Angle.Sweep<Scalar>) {
                let start = sweep.start.normalized.underlying
                let end = sweep.end.normalized.underlying
                isWhole = sweep.amount.underlying.magnitude >= Angle.Radian.Value<Scalar>.pi.two.underlying
                (low, high) = sweep.amount.underlying.sign == .minus ? (end, start) : (start, end)
            }
        }
    }

    extension Geometry.Passage {

        @inlinable
        func contains(_ angle: Angle.Radian.Value<Scalar>) -> Bool {
            if isWhole { return true }
            let turn = angle.normalized.underlying
            return low <= high ? turn >= low && turn <= high : turn >= low || turn <= high
        }
    }
#endif
