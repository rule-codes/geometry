#if Affine
    import Magnitude
    import Cardinal
    import Matrix
    import Affine
    import Displacement
    import Point
    import Vector
    import Tagged
    public import Scale
    import Angle
    import Trigonometry
    import Space
    public import Linear
    import Numeric
    public import Bezier
    import Ellipse
    import Ball

    extension Geometry {

        public typealias Bezier = Bezier::Bezier<Point<2>>
    }

    extension Geometry where Scalar: FloatingPoint {

        @inlinable
        public static func point(of bezier: Bezier, at t: Scale<1, Scalar>) -> Point<2> {
            bezier.point(at: t)
        }

        @inlinable
        public static func derivative(of bezier: Bezier, at t: Scale<1, Scalar>) -> Vector<2>? {
            bezier.derivative(at: t)
        }
    }

#endif
