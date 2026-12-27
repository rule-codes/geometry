#if Affine
    public import Finite
    public import Matrix
    public import Affine
    public import Point
    public import Displacement
    import Orthotope
    import Segment
    public import Vector
    public import Space
    public import Scale
    import Linear
    public import Tagged

    extension Geometry {
        public typealias X = Space::Space.Coordinate.X<Space>.Value<Scalar>
        public typealias Y = Space::Space.Coordinate.Y<Space>.Value<Scalar>
        public typealias Z = Space::Space.Coordinate.Z<Space>.Value<Scalar>

        @frozen public struct Point<let N: Int> {
            public var position: Tagged<Space, Point::Point<N, Scalar>>
            @inlinable public init(_ position: Tagged<Space, Point::Point<N, Scalar>>) { self.position = position }
            @inlinable public init(_ coordinates: InlineArray<N, Scalar>) {
                position = .init(_unchecked: Point::Point(coordinates: Vector::Vector(coordinates)))
            }
            @inlinable
            public init<U, E: Swift::Error>(_ other: Geometry<U, Space>.Point<N>, _ transform: (U) throws(E) -> Scalar) throws(E) {
                self.init(try Vector::Vector(other.coordinates).map(transform).components)
            }
        }
    }

    extension Geometry.Point {
        @inlinable
        public var coordinates: InlineArray<N, Scalar> {
            get { position.underlying.coordinates.components }
            set { position = .init(_unchecked: Point::Point(coordinates: Vector::Vector(newValue))) }
        }

        @inlinable
        public subscript(index: Finite.Ordinal<N>) -> Scalar {
            get { position.underlying[index] }
            set {
                var values = coordinates
                values[index] = newValue
                coordinates = values
            }
        }

        @inlinable
        public func map<Result, E: Swift::Error>(_ transform: (Scalar) throws(E) -> Result) throws(E) -> Geometry<Result, Space>.Point<N> {
            try Geometry<Result, Space>.Point<N>(self, transform)
        }

        @inlinable
        public func translated<Failure: Swift::Error>(
            by offset: Displacement::Displacement<N, Scalar>,
            using relationship: Affine<Self, Displacement::Displacement<N, Scalar>, Failure>
        ) throws(Failure) -> Self {
            try relationship.translated(self, by: offset)
        }
    }
    extension Geometry.Point: Equatable where Scalar: Equatable {}
    extension Geometry.Point: Hashable where Scalar: Hashable {}
    extension Geometry.Point: Sendable where Scalar: Sendable {}
    #if !hasFeature(Embedded)
        extension Geometry.Point: Encodable where Scalar: Encodable {
            public func encode(to encoder: any Encoder) throws {
                try position.underlying.coordinates.encode(to: encoder)
            }
        }
        extension Geometry.Point: Decodable where Scalar: Decodable {
            public init(from decoder: any Decoder) throws {
                self.init(try Vector::Vector<N, Scalar>(from: decoder).components)
            }
        }
    #endif
    extension Geometry.Point where Scalar: AdditiveArithmetic {
        @inlinable
        public static var zero: Self { .init(InlineArray(repeating: .zero)) }
        @inlinable
        public static var cartesian: Affine<Self, Displacement::Displacement<N, Scalar>, Never> {
            .init(
                translating: { point, delta in
                    Self((Vector::Vector(point.coordinates) + delta.components).components)
                },
                displacement: { start, end in
                    Displacement::Displacement(components: Vector::Vector(end.coordinates) - Vector::Vector(start.coordinates))
                }
            )
        }
    }
    extension Geometry.Point where N == 2, Scalar: AdditiveArithmetic {
        @inlinable
        public func translated(x: Scalar, y: Scalar) -> Self {
            .init((Vector::Vector(coordinates) + Vector::Vector([x, y])).components)
        }
    }
    extension Geometry.Point where Scalar: FloatingPoint {
        @inlinable
        public func distance(to other: Self) -> Geometry.Length {
            var squared: Scalar = .zero
            let offset = (Vector::Vector(other.coordinates) - Vector::Vector(coordinates)).components
            for i in offset.indices { squared += offset[i] * offset[i] }
            return Geometry.Length(squared.squareRoot())
        }
        @inlinable
        public func lerp(to other: Self, t: Scale<1, Scalar>) -> Self {
            let start = Vector::Vector(coordinates)
            return .init((start + (Vector::Vector(other.coordinates) - start).scaled(by: t.value)).components)
        }
    }
    extension Geometry.Point where N == 1 {
        @inlinable
        public var x: Geometry.X {
            get { .init(_unchecked: self[0]) }
            set { self[0] = newValue.underlying }
        }
        @inlinable
        public init(x: Geometry.X) { self.init([x.underlying]) }
    }
    extension Geometry.Point where N == 2 {
        @inlinable
        public var x: Geometry.X {
            get { .init(_unchecked: self[0]) }
            set { self[0] = newValue.underlying }
        }
        @inlinable
        public var y: Geometry.Y {
            get { .init(_unchecked: self[1]) }
            set { self[1] = newValue.underlying }
        }
        @inlinable
        public init(x: Geometry.X, y: Geometry.Y) { self.init([x.underlying, y.underlying]) }
    }
    extension Geometry.Point where N == 3 {
        @inlinable
        public var x: Geometry.X {
            get { .init(_unchecked: self[0]) }
            set { self[0] = newValue.underlying }
        }
        @inlinable
        public var y: Geometry.Y {
            get { .init(_unchecked: self[1]) }
            set { self[1] = newValue.underlying }
        }
        @inlinable
        public var z: Geometry.Z {
            get { .init(_unchecked: self[2]) }
            set { self[2] = newValue.underlying }
        }
        @inlinable
        public init(x: Geometry.X, y: Geometry.Y, z: Geometry.Z) { self.init([x.underlying, y.underlying, z.underlying]) }
    }

    extension Geometry.Point where N == 2, Scalar: Swift::Numeric {

        @inlinable
        public func transformed<Target>(
            by map: Matrix::Matrix<2, 3, Scalar>,
            to space: Target.Type
        ) -> Geometry<Scalar, Target>.Point<2> {
            let image = map.applied(to: Vector::Vector([self[0], self[1]]))
            return Geometry<Scalar, Target>.Point([image[0], image[1]])
        }

        @inlinable
        public func transformed(by map: Matrix::Matrix<2, 3, Scalar>) -> Self {
            transformed(by: map, to: Space.self)
        }
    }

#endif
