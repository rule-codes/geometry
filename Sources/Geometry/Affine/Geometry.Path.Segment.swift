#if Affine
    import Cardinal
    public import Direction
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

        @frozen public enum Segment {

            case line(Geometry.LineSegment)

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
            xAxisOrientation: Angle.Radian.Value<Scalar>,
            extent: Geometry.Ellipse.Arc.Extent,
            direction: Direction::Direction
        ) {
            let arc = Geometry.Ellipse.Arc(
                from: start,
                to: end,
                rx: rx,
                ry: ry,
                xAxisOrientation: xAxisOrientation,
                extent: extent,
                direction: direction
            )
            self = arc.map { .ellipticalArc($0) } ?? .line(Geometry.LineSegment(start: start, end: end))
        }
    }

    extension Array {

        @inlinable
        public init<Scalar: BinaryFloatingPoint & Numeric.Transcendental, Space>(
            segment: Geometry<Scalar, Space>.Path.Segment
        ) where Element == Geometry<Scalar, Space>.Bezier {
            self.init()
            reserveCapacity(Self.count(of: segment))
            append(segment: segment)
        }

        @inlinable
        static func count<Scalar: BinaryFloatingPoint & Numeric.Transcendental, Space>(
            of segment: Geometry<Scalar, Space>.Path.Segment
        ) -> Int where Element == Geometry<Scalar, Space>.Bezier {
            switch segment {
            case .line, .bezier:
                1

            case .arc(let arc):
                Geometry<Scalar, Space>.arcPieces(
                    sweep: arc.sweep.underlying,
                    start: arc.start.underlying,
                    end: arc.end.underlying
                )?.count ?? 0

            case .ellipticalArc(let arc):
                Geometry<Scalar, Space>.arcPieces(
                    sweep: arc.sweep.underlying,
                    start: arc.start.underlying,
                    end: arc.end.underlying
                )?.count ?? 0
            }
        }

        @inlinable
        mutating func append<Scalar: BinaryFloatingPoint & Numeric.Transcendental, Space>(
            segment: Geometry<Scalar, Space>.Path.Segment
        ) where Element == Geometry<Scalar, Space>.Bezier {
            switch segment {
            case .line(let seg):
                append(.linear(from: seg.start, to: seg.end))

            case .bezier(let bez):
                append(bez)

            case .arc(let arc):
                append(arc: arc)

            case .ellipticalArc(let arc):
                append(ellipticalArc: arc)
            }
        }
    }

    extension Geometry.Path.Segment where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public var beziers: [Geometry.Bezier] { .init(segment: self) }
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
                return Self.transformed(Geometry.Ellipse.Arc(arc), by: map, to: space)

            case .ellipticalArc(let arc):
                return Self.transformed(arc, by: map, to: space)
            }
        }

        @inlinable
        public func transformed(by map: Matrix::Matrix<2, 3, Scalar>) -> Self {
            transformed(by: map, to: Space.self)
        }

        @inlinable
        static func transformed<Target>(
            _ arc: Geometry.Ellipse.Arc,
            by map: Matrix::Matrix<2, 3, Scalar>,
            to space: Target.Type
        ) -> Geometry<Scalar, Target>.Path.Segment {
            guard let image = arc.transformed(by: map, to: space) else {
                return .line(
                    .init(
                        start: arc.point(at: 0).transformed(by: map, to: space),
                        end: arc.point(at: 1).transformed(by: map, to: space)
                    )
                )
            }
            return .ellipticalArc(image)
        }
    }

#endif
