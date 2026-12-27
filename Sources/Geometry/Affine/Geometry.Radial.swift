#if Affine
    public import Angle
    public import Cardinal
    import Point
    public import Scale
    import Trigonometry

    public import Numeric

    extension Geometry {

        @frozen public struct Radial {

            @usableFromInline
            let reach: @Sendable (Angle.Radian.Value<Scalar>) -> Radius

            @inlinable
            public init(_ radius: @escaping @Sendable (Angle.Radian.Value<Scalar>) -> Radius) {
                self.reach = radius
            }
        }
    }

    extension Geometry.Radial: Sendable {}

    extension Geometry.Radial {

        @inlinable
        public func radius(at angle: Angle.Radian.Value<Scalar>) -> Geometry.Radius {
            reach(angle)
        }

        @inlinable
        public init(radius: Geometry.Radius) where Scalar: Sendable {
            self.init { _ in radius }
        }
    }

    extension Geometry.Radial where Scalar: FloatingPoint {

        @inlinable
        public func mixed(to other: Self, at t: Scale<1, Scalar>) -> Self where Scalar: Sendable {
            let share: Scalar = t.value
            return Self { angle in
                let from: Scalar = self.reach(angle).underlying
                let to: Scalar = other.reach(angle).underlying
                return Geometry.Radius(from + (to - from) * share)
            }
        }
    }

    extension Geometry.Radial where Scalar: FloatingPoint & Sendable {

        @inlinable
        public func rotated(by angle: Angle.Radian.Value<Scalar>) -> Self {
            Self { direction in self.reach(Angle.Radian.Value(_unchecked: direction.underlying - angle.underlying)) }
        }

        @inlinable
        public func scaled(by factor: Scale<1, Scalar>) -> Self {
            let factor: Scalar = factor.value
            return Self { direction in Geometry.Radius(self.reach(direction).underlying * factor) }
        }
    }

    extension Geometry.Radial where Scalar: BinaryFloatingPoint & Numeric.Transcendental & Sendable {

        @inlinable
        public init(_ star: Geometry.Star) {
            self.init { angle in star.radius(at: angle) }
        }
    }

    extension Geometry.Radial where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public func vertices(about center: Geometry.Point<2>, count: Cardinal) -> [Geometry.Point<2>] {
            let total = Int(clamping: count)
            return (0..<total).map { index in
                let angle = Angle.Radian.Value<Scalar>(Scalar(2) * Scalar.pi * Scalar(index) / Scalar(total))
                let distance: Scalar = reach(angle).underlying
                return Geometry.Point<2>([
                    center[0] + distance * angle.cos.value,
                    center[1] + distance * angle.sin.value,
                ])
            }
        }
    }

    extension Geometry.Path where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public init?(
            _ radial: Geometry.Radial,
            about center: Geometry.Point<2>,
            samples: Cardinal,
            joined join: Geometry.Radial.Join = .straight
        ) {
            let corners = radial.vertices(about: center, count: samples)
            let path: Self? =
                switch join {
                case .straight: Self.polygon(vertices: corners)

                case .smooth: Self.loop(through: corners)
                }
            guard let path else { return nil }
            self = path
        }
    }
#endif
