#if Affine
    import Affine
    import Displacement
    import Point
    import Vector
    import Tagged
    import Scale
    import Angle
    import Trigonometry
    public import Linear
    import Line
    public import Segment

    extension Linear.Vector where N == 2, Scalar: AdditiveArithmetic {

        @inlinable
        public init(from segment: Geometry<Scalar, Space>.LineSegment) {
            self.init(dx: segment.end.x - segment.start.x, dy: segment.end.y - segment.start.y)
        }
    }

#endif
