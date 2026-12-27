#if Affine
    public import Angle
    public import Cardinal
    import Point
    import Trigonometry

    public import Numeric

    extension Geometry {

        @frozen public struct Star {

            public var center: Point<2>

            public let points: Cardinal

            public var outer: Radius

            public var inner: Radius

            @inlinable
            public init?(points: Cardinal, outer: Radius, inner: Radius, at center: Point<2>) {
                guard points >= 2, points.rawValue <= UInt(Int.max / 2) else { return nil }
                self.center = center
                self.points = points
                self.outer = outer
                self.inner = inner
            }
        }
    }

    extension Geometry.Star: Sendable where Scalar: Sendable {}
    extension Geometry.Star: Equatable where Scalar: Equatable {}
    extension Geometry.Star: Hashable where Scalar: Hashable {}

    #if !hasFeature(Embedded)
        extension Geometry.Star: Codable where Scalar: Codable {
            private enum CodingKeys: String, CodingKey {
                case center, points, outer, inner
            }

            public init(from decoder: any Decoder) throws {
                let container = try decoder.container(keyedBy: CodingKeys.self)
                let count = try container.decode(Int.self, forKey: .points)
                let points: Cardinal
                do throws(Cardinal.Error) {
                    points = try Cardinal(count)
                } catch {
                    throw DecodingError.dataCorruptedError(forKey: .points, in: container, debugDescription: "A star's count of points is not negative")
                }
                guard
                    let star = Self(
                        points: points,
                        outer: try container.decode(Geometry.Radius.self, forKey: .outer),
                        inner: try container.decode(Geometry.Radius.self, forKey: .inner),
                        at: try container.decode(Geometry.Point<2>.self, forKey: .center)
                    )
                else {
                    throw DecodingError.dataCorruptedError(forKey: .points, in: container, debugDescription: "A star has at least two points, and no more than half the largest integer")
                }
                self = star
            }

            public func encode(to encoder: any Encoder) throws {
                var container = encoder.container(keyedBy: CodingKeys.self)
                try container.encode(center, forKey: .center)
                try container.encode(Int(bitPattern: points), forKey: .points)
                try container.encode(outer, forKey: .outer)
                try container.encode(inner, forKey: .inner)
            }
        }
    #endif

    extension Geometry.Star where Scalar: AdditiveArithmetic {

        @inlinable
        public init?(points: Cardinal, outer: Geometry.Radius, inner: Geometry.Radius) {
            self.init(points: points, outer: outer, inner: inner, at: .zero)
        }
    }

    extension Geometry.Star where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public func radius(at angle: Angle.Radian.Value<Scalar>) -> Geometry.Radius {
            let sector: Scalar = Scalar.pi / Scalar(Int(bitPattern: points))
            var within: Scalar = angle.underlying.truncatingRemainder(dividingBy: Scalar(2) * sector)
            if within < 0 { within += Scalar(2) * sector }
            if within > sector { within = Scalar(2) * sector - within }
            let notch = Angle.Radian.Value<Scalar>(sector)
            let direction = Angle.Radian.Value<Scalar>(within)
            let across: Scalar = inner.underlying * notch.cos.value - outer.underlying
            let down: Scalar = inner.underlying * notch.sin.value
            let reach: Scalar = outer.underlying * down / (direction.cos.value * down - direction.sin.value * across)
            return Geometry.Radius.quantized(reach)
        }

        @inlinable
        public var vertices: [Geometry.Point<2>] {
            (0..<(2 &* Int(clamping: points))).map(vertex)
        }

        @inlinable
        func vertex(_ index: Int) -> Geometry.Point<2> {
            let angle = Angle.Radian.Value<Scalar>(Scalar.pi * Scalar(index) / Scalar(Int(bitPattern: points)))
            let distance: Scalar = index.isMultiple(of: 2) ? outer.underlying : inner.underlying
            return Geometry.Point<2>([
                center[0] + distance * angle.cos.value,
                center[1] + distance * angle.sin.value,
            ])
        }
    }

    extension Geometry.Path where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public init(_ star: Geometry.Star) {
            let corners = star.vertices
            self.init(
                subpaths: [
                    Subpath(
                        start: star.vertex(0),
                        segments: zip(corners, corners.dropFirst() + corners.prefix(1)).map { start, end in
                            .line(Geometry.LineSegment(start: start, end: end))
                        },
                        isClosed: true
                    )
                ]
            )
        }
    }
#endif
