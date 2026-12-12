#if Affine
    import Angle
    import Point
    import Scale

    public import Numeric
    public import Cardinal

    extension Geometry.Path.Subpath where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public func prefix(length: Geometry.ArcLength) -> Self {
            let bezierSegments: Cardinal = 100
            var rest: Scalar = length.underlying
            guard rest < self.length(bezierSegments: bezierSegments).underlying else { return self }
            var pieces: [Geometry.Path.Segment] = segments
            if isClosed, let end, end != start {
                pieces.append(.line(Geometry.LineSegment(start: end, end: start)))
            }
            var kept: [Geometry.Path.Segment] = []
            kept.reserveCapacity(pieces.count)
            for piece in pieces {
                guard rest > 0 else { break }
                let whole: Scalar = piece.length(bezierSegments: bezierSegments)
                if rest >= whole {
                    kept.append(piece)
                    rest -= whole
                } else {
                    kept.append(piece.prefix(length: rest, of: whole, bezierSegments: bezierSegments))
                    rest = 0
                }
            }
            return Self(start: start, segments: kept, isClosed: false)
        }
    }
#endif
