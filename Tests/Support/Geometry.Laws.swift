#if Affine
    public import Geometry

    extension Geometry where Scalar: ~Copyable {

        public enum Laws {}
    }

    extension Geometry.Laws where Scalar: Equatable {

        @inlinable
        public static func coordinates<P: Geometry<Scalar, Space>.Planar>(_ value: P) -> Bool
        where P.Component == Scalar, P.Frame == Space {
            let rebuilt = P(x: value.x, y: value.y)
            let converted = P(planar: value.planar)
            return rebuilt.x == value.x && rebuilt.y == value.y && converted.x == value.x && converted.y == value.y
        }
    }
#endif
