#if Affine
    import Matrix
    import Affine
    import Displacement
    import Point
    import Vector
    public import Tagged
    import Scale
    public import Angle
    import Trigonometry
    public import Ellipse
    import Ball
    public import Magnitude
    import Rotation
    import Space
    import Linear
    public import Numeric
    import Cardinal

    extension Geometry where Scalar: BinaryFloatingPoint & Magnitude::Magnitude.Scalar {

        public typealias Ellipse = Ellipse::Ellipse<Point<2>, Scalar, Scalar>
    }

    extension Geometry where Scalar: BinaryFloatingPoint & Numeric.Transcendental & Magnitude::Magnitude.Scalar {

        @inlinable
        public static func area(of ellipse: Ellipse) -> Area {
            ellipse.area
        }

        @inlinable
        public static func contains(_ ellipse: Ellipse, point: Point<2>) -> Bool {
            ellipse.contains(point)
        }

        @inlinable
        public static func point(of ellipse: Ellipse, at t: Angle.Radian.Value<Scalar>) -> Point<2> {
            ellipse.point(at: t)
        }
    }

#endif
