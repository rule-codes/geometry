#if Affine
    public import Magnitude

    extension Geometry {

        @frozen public struct Annulus {

            public var center: Point<2>

            public let inner: Radius

            public let outer: Radius

            @inlinable
            public init?(center: Point<2>, inner: Radius, outer: Radius) where Scalar: Comparable & AdditiveArithmetic {
                guard inner.underlying >= .zero, inner.underlying <= outer.underlying else { return nil }
                self.center = center
                self.inner = inner
                self.outer = outer
            }
        }
    }

    extension Geometry.Annulus: Sendable where Scalar: Sendable {}
    extension Geometry.Annulus: Equatable where Scalar: Equatable {}
    extension Geometry.Annulus: Hashable where Scalar: Hashable {}

    #if !hasFeature(Embedded)
        extension Geometry.Annulus: Codable where Scalar: Codable & Comparable & AdditiveArithmetic {
            private enum CodingKeys: String, CodingKey {
                case center, inner, outer
            }

            public init(from decoder: any Decoder) throws {
                let container = try decoder.container(keyedBy: CodingKeys.self)
                guard
                    let annulus = Self(
                        center: try container.decode(Geometry.Point<2>.self, forKey: .center),
                        inner: try container.decode(Geometry.Radius.self, forKey: .inner),
                        outer: try container.decode(Geometry.Radius.self, forKey: .outer)
                    )
                else {
                    throw DecodingError.dataCorruptedError(
                        forKey: .inner,
                        in: container,
                        debugDescription: "An annulus's inner radius lies from zero to its outer radius"
                    )
                }
                self = annulus
            }

            public func encode(to encoder: any Encoder) throws {
                var container = encoder.container(keyedBy: CodingKeys.self)
                try container.encode(center, forKey: .center)
                try container.encode(inner, forKey: .inner)
                try container.encode(outer, forKey: .outer)
            }
        }
    #endif

    extension Geometry.Annulus where Scalar: FloatingPoint & Magnitude::Magnitude.Scalar {

        @inlinable
        public init?(center: Geometry.Point<2>, radius: Geometry.Radius, width: Geometry.Length) {
            guard width.underlying >= 0 else { return nil }
            let half: Scalar = width.underlying / 2
            self.init(
                center: center,
                inner: Geometry.Radius(radius.underlying - half),
                outer: Geometry.Radius(radius.underlying + half)
            )
        }

        @inlinable
        public var width: Geometry.Length {
            Geometry.Length(outer.underlying - inner.underlying)
        }

        @inlinable
        public var radius: Geometry.Radius {
            Geometry.Radius(_unchecked: (inner.underlying + outer.underlying) / 2)
        }

        @inlinable
        public func circle(_ boundary: Geometry.Annulus.Boundary) -> Geometry.Circle? {
            do {
                switch boundary {
                case .inner: return try Geometry.Circle(center: center, radius: inner)
                case .outer: return try Geometry.Circle(center: center, radius: outer)
                }
            } catch {
                return nil
            }
        }

        @inlinable
        public var area: Geometry.Area {
            let (o, i): (Scalar, Scalar) = (outer.underlying, inner.underlying)
            return Geometry.Area(Scalar.pi * (o * o - i * i))
        }

        @inlinable
        public func contains(_ point: Geometry.Point<2>) -> Bool {
            let distance: Scalar = center.distance(to: point).underlying
            return distance >= inner.underlying && distance <= outer.underlying
        }
    }
#endif
