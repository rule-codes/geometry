#if Affine
    public protocol __GeometryPlanar {
        associatedtype Component
        associatedtype Frame

        var x: Geometry<Component, Frame>.X { get set }

        var y: Geometry<Component, Frame>.Y { get set }

        init(x: Geometry<Component, Frame>.X, y: Geometry<Component, Frame>.Y)

        init(planar: Geometry<Component, Frame>.Point<2>)

        var planar: Geometry<Component, Frame>.Point<2> { get }
    }

    extension __GeometryPlanar {

        public typealias Plane = Geometry<Component, Frame>
    }

    extension __GeometryPlanar where Component: FloatingPoint {

        @inlinable
        public func distance(to other: Self) -> Plane.Length {
            planar.distance(to: other.planar)
        }
    }

    extension Geometry {

        public typealias Planar = __GeometryPlanar
    }

    extension Geometry.Point: __GeometryPlanar where N == 2 {

        public typealias Component = Scalar

        public typealias Frame = Space

        @inlinable
        public init(planar: Geometry.Point<2>) {
            self = planar
        }

        @inlinable
        public var planar: Geometry.Point<2> {
            self
        }
    }
#endif
