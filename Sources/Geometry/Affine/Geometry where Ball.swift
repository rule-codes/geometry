#if Affine
    import Affine
    import Displacement
    import Point
    import Vector
    public import Tagged
    import Scale
    import Angle
    import Trigonometry
    public import Line
    public import Ball
    import Bezier
    public import Magnitude
    import Space
    import Linear
    import Numeric

    extension Geometry where Scalar: Magnitude::Magnitude.Scalar {

        public typealias Ball<let N: Int> = Ball::Ball<Point<N>, Scalar>

        public typealias Circle = Ball<2>

        public typealias Sphere = Ball<3>
    }

    extension Geometry where Scalar: FloatingPoint & Magnitude::Magnitude.Scalar {

        @inlinable
        public static func area(of circle: Circle) -> Area {
            circle.area
        }

        @inlinable
        public static func bounds(of circle: Circle) -> Rectangle {
            circle.boundingBox
        }

        @inlinable
        public static func contains(_ circle: Circle, point: Point<2>) -> Bool {
            circle.contains(point)
        }

        @inlinable
        public static func contains(_ circle: Circle, _ other: Circle) -> Bool {
            circle.contains(other)
        }

        @inlinable
        public static func intersects(_ circle1: Circle, _ circle2: Circle) -> Bool {
            circle1.intersects(circle2)
        }

        @inlinable
        public static func intersection(_ circle: Circle, _ line: Line) -> [Point<2>] {
            circle.intersection(with: line)
        }

        @inlinable
        public static func intersection(_ circle1: Circle, _ circle2: Circle) -> [Point<2>] {
            circle1.intersection(with: circle2)
        }
    }

    extension Geometry where Scalar: FloatingPoint & Magnitude::Magnitude.Scalar {

        @inlinable
        public static func area(of sphere: Sphere) -> Scalar {
            Scalar(4) * Scalar.pi * sphere.radius.value * sphere.radius.value
        }

        @inlinable
        public static func volume(of sphere: Sphere) -> Scalar {
            let radius = sphere.radius.value
            return (Scalar(4) / Scalar(3)) * Scalar.pi * radius * radius * radius
        }
    }

#endif
