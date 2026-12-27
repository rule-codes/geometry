#if Affine
    extension Geometry where Scalar: FloatingPoint {

        @inlinable
        @inline(__always)
        static func isOrdinary(_ square: Scalar) -> Bool {
            let least = Scalar.leastNormalMagnitude.squareRoot().squareRoot()
            return square > least && square * least < 1
        }

        @inlinable
        static func unit(_ lengths: (Scalar, Scalar), _ others: (Scalar, Scalar)) -> Scalar? {
            let reach = max(max(lengths.0.magnitude, lengths.1.magnitude), max(others.0.magnitude, others.1.magnitude))
            guard reach > 0, reach.isFinite else { return nil }
            return reach.significand / reach
        }
    }
#endif
