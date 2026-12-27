#if Affine
    public import Direction
    public import Magnitude
    public import Numeric
    import Point
    import Vector

    extension Geometry where Scalar: BinaryFloatingPoint & Magnitude::Magnitude.Scalar {

        // UNFROZEN: the kinds of region may grow, such as an intersection.
        public enum Region {

            case ball(Geometry.Circle)

            case rectangle(Geometry.Rectangle, radius: Scalar)

            case superellipse(Geometry.Superellipse)

            case path(Geometry.Path)

            case union([Region], radius: Scalar)
        }
    }

    extension Geometry.Region: Sendable where Scalar: Sendable {}
    extension Geometry.Region: Equatable where Scalar: Equatable {}
    extension Geometry.Region: Hashable where Scalar: Hashable {}

    extension Geometry.Region where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public init(_ path: Geometry.Path, tolerance: Geometry.Length) throws(Geometry.Path.Error) {
            self = .path(try path.flattened(tolerance: tolerance))
        }

        @inlinable
        public static func capsule(_ rectangle: Geometry.Rectangle) -> Self {
            let width = rectangle.urx.underlying - rectangle.llx.underlying
            let height = rectangle.ury.underlying - rectangle.lly.underlying
            return .rectangle(rectangle, radius: Swift.min(width.magnitude, height.magnitude) / 2)
        }

        @inlinable
        public func sample(at point: Geometry.Point<2>) -> Sample {
            sample(point[0], point[1])
        }

        @inlinable
        public func distance(to point: Geometry.Point<2>) -> Scalar {
            sample(point[0], point[1]).distance
        }

        @inlinable
        func sample(_ x: Scalar, _ y: Scalar) -> Sample {
            switch self {
            case .ball(let circle):
                return .ball(x - circle.center[0], y - circle.center[1], radius: circle.radius.value)

            case .rectangle(let rectangle, let radius):
                let left = Swift.min(rectangle.llx.underlying, rectangle.urx.underlying)
                let right = Swift.max(rectangle.llx.underlying, rectangle.urx.underlying)
                let top = Swift.min(rectangle.lly.underlying, rectangle.ury.underlying)
                let bottom = Swift.max(rectangle.lly.underlying, rectangle.ury.underlying)
                return .box(x - (left + right) / 2, y - (top + bottom) / 2, halfX: (right - left) / 2, halfY: (bottom - top) / 2, radius: radius)

            case .superellipse(let shape):
                return shape.sample(x, y)

            case .path(let path):
                return .polygon(x, y, side: path.contains(Geometry.Point<2>([x, y]), rule: .nonzero) ? .inside : .outside) { visit in
                    for subpath in path.subpaths {
                        let first = (x: subpath.start[0], y: subpath.start[1])
                        var previous = first
                        for index in subpath.segments.indices {
                            if let end = subpath.segments[index].end {
                                visit(previous.x, previous.y, end[0], end[1])
                                previous = (end[0], end[1])
                            }
                        }
                        visit(previous.x, previous.y, first.x, first.y)
                    }
                }

            case .union(let regions, let radius):
                guard var total = regions.first?.sample(x, y) else { return Sample(distance: .infinity, x: 0, y: 0) }
                for region in regions.dropFirst() {
                    total = total.joined(with: region.sample(x, y), radius: radius)
                }
                return total
            }
        }

        @inlinable
        public var boundingBox: Geometry.Rectangle? {
            guard let box = bounds else { return nil }
            return Geometry.Rectangle(llx: .quantized(box.0), lly: .quantized(box.1), urx: .quantized(box.2), ury: .quantized(box.3))
        }

        @inlinable
        var bounds: (Scalar, Scalar, Scalar, Scalar)? {
            switch self {
            case .ball(let circle):
                let radius = circle.radius.value.magnitude
                return (circle.center[0] - radius, circle.center[1] - radius, circle.center[0] + radius, circle.center[1] + radius)

            case .superellipse(let shape):
                let rectangle = shape.rectangle
                let xs = (rectangle.llx.underlying, rectangle.urx.underlying)
                let ys = (rectangle.lly.underlying, rectangle.ury.underlying)
                return (Swift.min(xs.0, xs.1), Swift.min(ys.0, ys.1), Swift.max(xs.0, xs.1), Swift.max(ys.0, ys.1))

            case .rectangle(let rectangle, _):
                let xs = (rectangle.llx.underlying, rectangle.urx.underlying)
                let ys = (rectangle.lly.underlying, rectangle.ury.underlying)
                return (Swift.min(xs.0, xs.1), Swift.min(ys.0, ys.1), Swift.max(xs.0, xs.1), Swift.max(ys.0, ys.1))

            case .path(let path):
                var box: (Scalar, Scalar, Scalar, Scalar)?
                for subpath in path.subpaths {
                    func include(_ point: Geometry.Point<2>) {
                        let old = box ?? (point[0], point[1], point[0], point[1])
                        box = (Swift.min(old.0, point[0]), Swift.min(old.1, point[1]), Swift.max(old.2, point[0]), Swift.max(old.3, point[1]))
                    }
                    include(subpath.start)
                    for segment in subpath.segments { if let end = segment.end { include(end) } }
                }
                return box

            case .union(let regions, let radius):
                var box: (Scalar, Scalar, Scalar, Scalar)?
                for region in regions {
                    if let inner = region.bounds {
                        let old = box ?? inner
                        box = (Swift.min(old.0, inner.0), Swift.min(old.1, inner.1), Swift.max(old.2, inner.2), Swift.max(old.3, inner.3))
                    }
                }
                let grow = Swift.max(radius.isNaN ? 0 : radius, 0) / 4
                return box.map { ($0.0 - grow, $0.1 - grow, $0.2 + grow, $0.3 + grow) }
            }
        }
    }
#endif
