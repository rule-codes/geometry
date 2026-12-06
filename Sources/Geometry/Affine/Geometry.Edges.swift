#if Affine
    public import Ordinal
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

    extension Geometry {

        public struct Edges<let N: Int> {

            public var segments: InlineArray<N, Line.Segment>

            @inlinable
            public init(_ segments: InlineArray<N, Line.Segment>) {
                self.segments = segments
            }
        }
    }

    extension Geometry.Edges: Sendable where Scalar: Sendable {}

    extension Geometry.Edges: Equatable where Scalar: Equatable {

        @inlinable
        public static func == (lhs: Self, rhs: Self) -> Bool {
            for i in lhs.segments.indices {
                if lhs.segments[i] != rhs.segments[i] {
                    return false
                }
            }
            return true
        }
    }

    extension Geometry.Edges: Hashable where Scalar: Hashable {

        @inlinable
        public func hash(into hasher: inout Hasher) {
            for i in 0..<N {
                hasher.combine(segments[i])
            }
        }
    }

    extension Geometry.Edges where N == 3 {

        @inlinable
        public var ab: Geometry.Line.Segment {
            get { segments[0] }
            set { segments[0] = newValue }
        }

        @inlinable
        public var bc: Geometry.Line.Segment {
            get { segments[1] }
            set { segments[1] = newValue }
        }

        @inlinable
        public var ca: Geometry.Line.Segment {
            get { segments[2] }
            set { segments[2] = newValue }
        }
    }

    extension Geometry.Edges where N == 4 {

        @inlinable
        public var ab: Geometry.Line.Segment {
            get { segments[0] }
            set { segments[0] = newValue }
        }

        @inlinable
        public var bc: Geometry.Line.Segment {
            get { segments[1] }
            set { segments[1] = newValue }
        }

        @inlinable
        public var cd: Geometry.Line.Segment {
            get { segments[2] }
            set { segments[2] = newValue }
        }

        @inlinable
        public var da: Geometry.Line.Segment {
            get { segments[3] }
            set { segments[3] = newValue }
        }
    }

    extension Geometry.Edges {

        @inlinable
        public subscript(index: Ordinal) -> Geometry.Line.Segment {
            get { segments[index] }
            set { segments[index] = newValue }
        }
    }

#endif
