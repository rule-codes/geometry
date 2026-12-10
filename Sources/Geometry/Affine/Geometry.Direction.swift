#if Affine
    import Affine
    import Displacement
    import Point
    import Vector
    public import Tagged
    import Scale
    import Angle
    import Trigonometry

    import Space
    public import Linear

    extension Geometry where Scalar: FloatingPoint {

        @frozen public enum Direction {
            case right, up, left, down
        }
    }

    extension Geometry.Direction where Scalar: FloatingPoint {

        @inlinable
        public var unitVector: Geometry.Vector<2> {
            switch self {
            case .right: return Geometry.Vector(dx: .init(_unchecked: 1), dy: .init(_unchecked: 0))
            case .up: return Geometry.Vector(dx: .init(_unchecked: 0), dy: .init(_unchecked: 1))
            case .left: return Geometry.Vector(dx: .init(_unchecked: -1), dy: .init(_unchecked: 0))
            case .down: return Geometry.Vector(dx: .init(_unchecked: 0), dy: .init(_unchecked: -1))
            }
        }
    }

#endif
