#if Affine
    import Matrix
    import Affine
    import Displacement
    import Point
    import Vector
    public import Tagged
    import Scale
    public import Angle
    import Trigonometry
    import Space
    import Linear
    public import Numeric
    public import Ellipse
    import Magnitude
    public import Cardinal
    public import Bezier
    import Ball
    import Direction
    public import Arc

    extension Array {

        @inlinable
        public init<Scalar: BinaryFloatingPoint & Numeric.Transcendental, Space>(
            arc: Geometry<Scalar, Space>.Arc
        ) where Element == Geometry<Scalar, Space>.Bezier {
            self = []
            append(arc: arc, reserving: true)
        }

        @inlinable
        mutating func append<Scalar: BinaryFloatingPoint & Numeric.Transcendental, Space>(
            arc: Geometry<Scalar, Space>.Arc,
            reserving: Bool = false
        ) where Element == Geometry<Scalar, Space>.Bezier {
            guard
                let pieces = Geometry<Scalar, Space>.arcPieces(
                    sweep: arc.sweep.underlying,
                    start: arc.start.underlying,
                    end: arc.end.underlying
                )
            else { return }
            if reserving { reserveCapacity(pieces.count) }
            var currentAngle = arc.start
            for _ in stride(from: 0, to: pieces.count, by: 1) {
                let nextAngle: Angle.Radian.Value<Scalar> = currentAngle + Angle.Radian.Value(_unchecked: pieces.angle)
                append(Self.arcSegmentToBezier(arc: arc, from: currentAngle, to: nextAngle))
                currentAngle = nextAngle
            }
        }

        @inlinable
        static func arcSegmentToBezier<
            Scalar: BinaryFloatingPoint & Numeric.Transcendental,
            Space
        >(
            arc: Geometry<Scalar, Space>.Arc,
            from start: Angle.Radian.Value<Scalar>,
            to end: Angle.Radian.Value<Scalar>
        ) -> Geometry<Scalar, Space>.Bezier where Element == Geometry<Scalar, Space>.Bezier {
            let corners = Geometry<Scalar, Space>.arcCorners(arc, from: start, to: end)
            return .cubic(from: corners.0, control1: corners.1, control2: corners.2, to: corners.3)
        }
    }

    extension Array {

        @inlinable
        public init<Scalar: FloatingPoint, Space>(
            subdividing bezier: Geometry<Scalar, Space>.Bezier,
            into count: Cardinal
        ) where Element == Geometry<Scalar, Space>.Point<2> {
            self = bezier.subdivide(into: count)
        }
    }

    extension Array {

        @inlinable
        public init<Scalar: BinaryFloatingPoint & Numeric.Transcendental, Space>(
            ellipticalArc arc: Geometry<Scalar, Space>.Ellipse.Arc
        ) where Element == Geometry<Scalar, Space>.Bezier {
            self = []
            append(ellipticalArc: arc, reserving: true)
        }

        @inlinable
        mutating func append<Scalar: BinaryFloatingPoint & Numeric.Transcendental, Space>(
            ellipticalArc arc: Geometry<Scalar, Space>.Ellipse.Arc,
            reserving: Bool = false
        ) where Element == Geometry<Scalar, Space>.Bezier {
            guard
                let pieces = Geometry<Scalar, Space>.arcPieces(
                    sweep: arc.sweep.underlying,
                    start: arc.start.underlying,
                    end: arc.end.underlying
                )
            else { return }
            if reserving { reserveCapacity(pieces.count) }
            var currentAngle = arc.start
            for _ in stride(from: 0, to: pieces.count, by: 1) {
                let nextAngle: Angle.Radian.Value<Scalar> = currentAngle + Angle.Radian.Value(_unchecked: pieces.angle)
                append(Self.ellipticalArcSegmentToBezier(arc: arc, from: currentAngle, to: nextAngle))
                currentAngle = nextAngle
            }
        }

        @inlinable
        static func ellipticalArcSegmentToBezier<
            Scalar: BinaryFloatingPoint & Numeric.Transcendental,
            Space
        >(
            arc: Geometry<Scalar, Space>.Ellipse.Arc,
            from start: Angle.Radian.Value<Scalar>,
            to end: Angle.Radian.Value<Scalar>
        ) -> Geometry<Scalar, Space>.Bezier where Element == Geometry<Scalar, Space>.Bezier {
            let corners = Geometry<Scalar, Space>.ellipticalArcCorners(arc, from: start, to: end)
            return .cubic(from: corners.0, control1: corners.1, control2: corners.2, to: corners.3)
        }
    }
#endif
