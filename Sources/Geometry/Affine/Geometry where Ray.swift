#if Affine
    import Affine
    import Displacement
    import Point
    import Vector
    public import Tagged
    public import Scale
    import Angle
    import Trigonometry
    import Space
    public import Linear
    import Line
    public import Ray
    import Ball
    import Segment

    extension Geometry where Scalar: AdditiveArithmetic {

        public typealias Ray = Ray::Ray<Point<2>, Vector<2>>
    }

    extension Geometry where Scalar: FloatingPoint {

        @inlinable
        public static func point(of ray: Ray, at t: Scale<1, Scalar>) -> Point<2> {
            ray.point(at: t)
        }

        @inlinable
        public static func contains(_ ray: Ray, point: Point<2>) -> Bool {
            ray.contains(point)
        }

        @inlinable
        public static func distance(from ray: Ray, to point: Point<2>) -> Distance {
            ray.distance(to: point)
        }
    }

#endif
