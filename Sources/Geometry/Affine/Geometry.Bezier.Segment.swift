#if Affine
    import Cardinal
    import Matrix
    import Affine
    import Displacement
    import Point
    import Vector
    import Tagged
    import Scale
    import Angle
    import Trigonometry

    import Space
    import Linear
    import Numeric

    extension Geometry.Bezier {

        public struct Segment {

            public let start: Geometry.Point<2>

            public let control1: Geometry.Point<2>

            public let control2: Geometry.Point<2>

            public let end: Geometry.Point<2>

            @inlinable
            public init(
                start: Geometry.Point<2>,
                control1: Geometry.Point<2>,
                control2: Geometry.Point<2>,
                end: Geometry.Point<2>
            ) {
                self.start = start
                self.control1 = control1
                self.control2 = control2
                self.end = end
            }
        }
    }

    extension Geometry.Bezier.Segment: Sendable where Scalar: Sendable {}

#endif
