#if Affine
    import Cardinal
    import Direction
    public import Matrix
    import Affine
    import Displacement
    import Point
    import Vector
    public import Tagged
    import Scale
    import Angle
    import Trigonometry

    public import Numeric

    extension Geometry.Path {

        public enum Segment {

            case line(Geometry.Line.Segment)

            case bezier(Geometry.Bezier)

            case arc(Geometry.Arc)

            case ellipticalArc(Geometry.Ellipse.Arc)
        }
    }

    extension Geometry.Path.Segment: Sendable where Scalar: Sendable {}
    extension Geometry.Path.Segment: Equatable where Scalar: Equatable {}
    extension Geometry.Path.Segment: Hashable where Scalar: Hashable {}

    #if !hasFeature(Embedded)
        extension Geometry.Path.Segment: Codable where Scalar: Codable {}
    #endif

    extension Geometry.Path.Segment where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @available(*, deprecated, renamed: "start")
        @inlinable
        public var startPoint: Geometry.Point<2>? { start }

        @available(*, deprecated, renamed: "end")
        @inlinable
        public var endPoint: Geometry.Point<2>? { end }

        @inlinable
        public var start: Geometry.Point<2>? {
            switch self {
            case .line(let seg): return seg.start
            case .bezier(let bez): return bez.start
            case .arc(let arc): return arc.point(at: 0)
            case .ellipticalArc(let arc): return arc.point(at: 0)
            }
        }

        @inlinable
        public var end: Geometry.Point<2>? {
            switch self {
            case .line(let seg): return seg.end
            case .bezier(let bez): return bez.end
            case .arc(let arc): return arc.point(at: 1)
            case .ellipticalArc(let arc): return arc.point(at: 1)
            }
        }
    }

    extension Geometry.Path.Segment where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public init(
            from start: Geometry.Point<2>,
            to end: Geometry.Point<2>,
            rx: Geometry.Length,
            ry: Geometry.Length,
            xAxisRotation: Angle.Radian.Value<Scalar>,
            extent: Geometry.Ellipse.Arc.Extent,
            direction: Geometry.Ellipse.Arc.Direction
        ) {
            let arc = Geometry.Ellipse.Arc(
                from: start,
                to: end,
                rx: rx,
                ry: ry,
                xAxisRotation: xAxisRotation,
                extent: extent,
                direction: direction
            )
            self = arc.map { .ellipticalArc($0) } ?? .line(Geometry.Line.Segment(start: start, end: end))
        }
    }

    extension Array {

        @inlinable
        public init<Scalar: BinaryFloatingPoint & Numeric.Transcendental, Space>(
            segment: Geometry<Scalar, Space>.Path.Segment
        ) where Element == Geometry<Scalar, Space>.Bezier {
            switch segment {
            case .line(let seg):
                self = [.linear(from: seg.start, to: seg.end)]

            case .bezier(let bez):
                self = [bez]

            case .arc(let arc):
                self.init(arc: arc)

            case .ellipticalArc(let arc):
                self.init(ellipticalArc: arc)
            }
        }
    }

    extension Geometry.Path.Segment where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @available(*, deprecated, message: "rewrite: beziers")
        @inlinable
        public func toBeziers() -> [Geometry.Bezier] { beziers }

        /// The segment as Béziers: a line as one linear Bézier, an arc as cubic Béziers.
        @inlinable
        public var beziers: [Geometry.Bezier] { .init(segment: self) }
    }

    extension Geometry.Path.Segment {

        @inlinable
        public func map<Result, E: Swift::Error>(
            _ transform: (Scalar) throws(E) -> Result
        ) throws(E) -> Geometry<Result, Space>.Path.Segment {
            switch self {
            case .line(let seg):
                return .line(try seg.map { point throws(E) in try point.map(transform) })

            case .bezier(let bez):
                return .bezier(try bez.map(transform))

            case .arc(let arc):
                return .arc(try arc.map(transform))

            case .ellipticalArc(let arc):
                return .ellipticalArc(try arc.map(transform))
            }
        }
    }

    extension Geometry.Path.Segment where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public func transformed<Target>(
            by map: Matrix::Matrix<2, 3, Scalar>,
            to space: Target.Type
        ) -> Geometry<Scalar, Target>.Path.Segment {
            switch self {
            case .line(let segment):
                return .line(
                    .init(
                        start: segment.start.transformed(by: map, to: space),
                        end: segment.end.transformed(by: map, to: space)
                    )
                )

            case .bezier(let bezier):
                return .bezier(bezier.transformed(by: map, to: space))

            case .arc(let arc):
                return .ellipticalArc(arc.transformed(by: map, to: space))

            case .ellipticalArc(let arc):
                return .ellipticalArc(arc.transformed(by: map, to: space))
            }
        }

        @inlinable
        public func transformed(by map: Matrix::Matrix<2, 3, Scalar>) -> Self {
            transformed(by: map, to: Space.self)
        }
    }

#endif
