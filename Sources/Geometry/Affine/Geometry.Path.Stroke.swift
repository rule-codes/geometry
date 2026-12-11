#if Affine
    extension Geometry.Path {

        // UNFROZEN: a stroke style that may gain fields, such as a dash pattern.
        public struct Stroke {

            public var width: Geometry.Length

            public var join: Join

            public var cap: Cap

            @inlinable
            public init(width: Geometry.Length, join: Join, cap: Cap) {
                self.width = width
                self.join = join
                self.cap = cap
            }
        }
    }

    extension Geometry.Path.Stroke: Sendable where Scalar: Sendable {}
    extension Geometry.Path.Stroke: Equatable where Scalar: Equatable {}
    extension Geometry.Path.Stroke: Hashable where Scalar: Hashable {}
#endif
