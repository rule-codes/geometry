#if Affine
    import Affine
    import Displacement
    import Point
    import Vector
    public import Tagged
    import Scale
    import Angle
    import Direction
    import Trigonometry
    import Space
    public import Linear
    public import Polygon
    import Segment

    extension Geometry {

        public typealias Polygon = Polygon::Polygon<Point<2>>
    }

    extension Geometry where Scalar: FloatingPoint {

        @inlinable
        public static func area(of polygon: Polygon) -> Area { polygon.area }

        @inlinable
        public static func shoelace(of polygon: Polygon) -> Linear<Scalar, Space>.Area { polygon.shoelace }

        @inlinable
        public static func perimeter(of polygon: Polygon) -> Perimeter { polygon.perimeter }

        @inlinable
        public static func centroid(of polygon: Polygon) -> Point<2>? { polygon.centroid }
    }

#endif
