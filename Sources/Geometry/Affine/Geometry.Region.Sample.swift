#if Affine
    public import Vector

    extension Geometry.Region {

        @frozen public struct Sample {

            public var distance: Scalar

            public var gradient: Vector::Vector<2, Scalar>

            @inlinable
            public init(distance: Scalar, gradient: Vector::Vector<2, Scalar>) {
                self.distance = distance
                self.gradient = gradient
            }
        }
    }

    extension Geometry.Region.Sample: Sendable where Scalar: Sendable {}
    extension Geometry.Region.Sample: Equatable where Scalar: Equatable {}
    extension Geometry.Region.Sample: Hashable where Scalar: Hashable {}

    extension Geometry.Region.Sample where Scalar: BinaryFloatingPoint {

        @inlinable
        init(distance: Scalar, x: Scalar, y: Scalar) {
            self.init(distance: distance, gradient: Vector::Vector<2, Scalar>([x, y]))
        }

        @inlinable
        public func joined(with other: Self, radius: Scalar) -> Self {
            let a = distance
            let b = other.distance
            guard radius > 0, radius.isFinite, (a - b).magnitude < radius else { return a <= b ? self : other }
            let h = Swift.min(Swift.max(0.5 + (b - a) / (Scalar(2) * radius), 0), 1)
            let joined = b + (a - b) * h - radius * h * (Scalar(1) - h)
            let x = other.gradient[0] + (gradient[0] - other.gradient[0]) * h
            let y = other.gradient[1] + (gradient[1] - other.gradient[1]) * h
            return Self(distance: joined, gradient: Vector::Vector<2, Scalar>([x, y]))
        }
    }
#endif
