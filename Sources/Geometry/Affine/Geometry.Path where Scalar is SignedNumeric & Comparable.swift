#if Affine
    import Affine
    import Displacement
    import Point
    import Vector
    import Tagged
    import Scale
    import Angle
    public import Direction
    import Trigonometry
    import Space
    import Linear
    public import Polygon
    import Segment

    extension Geometry.Path where Scalar: SignedNumeric & Comparable {

        @inlinable
        public init(_ polygons: some Swift::Sequence<Geometry.Polygon>, winding: Direction::Direction.Winding? = nil) {
            self.init(
                subpaths: polygons.map { polygon -> Subpath in
                    let first = polygon.first
                    let reverse: Bool =
                        switch winding {
                        case nil: false

                        case .counterclockwise: polygon.isClockwise

                        case .clockwise: polygon.isCounterClockwise
                        }
                    let corners = reverse ? [first] + polygon.vertices.dropFirst().reversed() : polygon.vertices
                    return Subpath(
                        start: first,
                        segments: Self.lines(through: corners),
                        isClosed: true
                    )
                }
            )
        }
    }

#endif
