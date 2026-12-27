#if Affine
    public import Magnitude
    public import Numeric

    extension Geometry {

        @frozen public struct Superellipse {

            public var rectangle: Geometry.Rectangle

            public var radius: Scalar

            public var exponent: Scalar

            @inlinable
            public init(_ rectangle: Geometry.Rectangle, radius: Scalar, exponent: Scalar) {
                self.rectangle = rectangle
                self.radius = radius
                self.exponent = exponent
            }
        }
    }

    extension Geometry.Superellipse: Sendable where Scalar: Sendable {}
    extension Geometry.Superellipse: Equatable where Scalar: Equatable {}
    extension Geometry.Superellipse: Hashable where Scalar: Hashable {}

    extension Geometry.Superellipse where Scalar: BinaryFloatingPoint & Numeric.Transcendental & Magnitude::Magnitude.Scalar {

        @inlinable
        public func sample(_ x: Scalar, _ y: Scalar) -> Geometry.Region.Sample {
            let left = Swift.min(rectangle.llx.underlying, rectangle.urx.underlying)
            let right = Swift.max(rectangle.llx.underlying, rectangle.urx.underlying)
            let top = Swift.min(rectangle.lly.underlying, rectangle.ury.underlying)
            let bottom = Swift.max(rectangle.lly.underlying, rectangle.ury.underlying)
            return .box(
                x - (left + right) / 2,
                y - (top + bottom) / 2,
                halfX: (right - left) / 2,
                halfY: (bottom - top) / 2,
                radius: radius,
                exponent: exponent
            )
        }
    }

    extension Geometry.Path where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public init(_ shape: Geometry.Superellipse, tolerance: Geometry.Length) {
            let rectangle = shape.rectangle
            let left = Swift.min(rectangle.llx.underlying, rectangle.urx.underlying)
            let right = Swift.max(rectangle.llx.underlying, rectangle.urx.underlying)
            let lower = Swift.min(rectangle.lly.underlying, rectangle.ury.underlying)
            let upper = Swift.max(rectangle.lly.underlying, rectangle.ury.underlying)
            let round = Swift.min(Swift.max(shape.radius.isNaN ? 0 : shape.radius, 0), Swift.min(right - left, upper - lower) / 2)
            let n = Swift.max(shape.exponent.isNaN ? 2 : shape.exponent, 1)
            let tolerance = tolerance.underlying > 0 ? tolerance.underlying : Scalar(1) / 100
            let wanted = Scalar.pi / 2 * (n * round / (Scalar(8) * tolerance)).squareRoot()
            let count = wanted.isFinite ? Swift.max(Int(Swift.min(wanted.rounded(.up), 1024)), 2) : 2
            func at(_ x: Scalar, _ y: Scalar) -> Geometry.Point<2> {
                Geometry.Point(x: Geometry.X.quantized(x), y: Geometry.Y.quantized(y))
            }
            var points: [Geometry.Point<2>] = []
            points.reserveCapacity(round > 0 ? 4 &* (count &+ 1) &+ 1 : 5)
            func corner(_ x: Scalar, _ y: Scalar, from quarter: Int) {
                guard round > 0 else {
                    points.append(at(x, y))
                    return
                }
                for step in 0...count {
                    let angle = (Scalar(quarter) + Scalar(step) / Scalar(count)) * Scalar.pi / 2
                    let c = Scalar._cos(angle)
                    let s = Scalar._sin(angle)
                    let (ac, as_) = (c.magnitude, s.magnitude)
                    let largest = Swift.max(ac, as_)
                    func power(_ value: Scalar) -> Scalar { value > 0 ? Scalar._exp(n * Scalar._log(value / largest)) : 0 }
                    let norm = largest * Scalar._exp(Scalar._log(power(ac) + power(as_)) / n)
                    points.append(at(x + round * c / norm, y + round * s / norm))
                }
            }
            corner(right - round, lower + round, from: 3)
            corner(right - round, upper - round, from: 0)
            corner(left + round, upper - round, from: 1)
            corner(left + round, lower + round, from: 2)
            let start = points[0]
            points.append(start)
            var segments: [Segment] = []
            segments.reserveCapacity(points.count)
            for (point, next) in zip(points, points.dropFirst()) where point != next {
                segments.append(.line(Geometry.LineSegment(start: point, end: next)))
            }
            self.init(subpaths: [Subpath(start: start, segments: segments, isClosed: true)])
        }
    }
#endif
