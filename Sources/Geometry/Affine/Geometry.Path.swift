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

    extension Geometry {

        public struct Path {

            public var subpaths: [Subpath]

            @inlinable
            public init(subpaths: consuming [Subpath]) {
                self.subpaths = subpaths
            }
        }
    }

    extension Geometry.Path: Sendable where Scalar: Sendable {}
    extension Geometry.Path: Equatable where Scalar: Equatable {}
    extension Geometry.Path: Hashable where Scalar: Hashable {}

    #if !hasFeature(Embedded)
        extension Geometry.Path: Codable where Scalar: Codable {}
    #endif

    extension Geometry.Path {

        @inlinable
        public var isEmpty: Bool { subpaths.isEmpty }

        @inlinable
        public var segmentCount: Int {
            subpaths.reduce(0) { $0 + $1.segments.count }
        }
    }

    extension Geometry.Path where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @available(*, deprecated, message: "rewrite: beziers")
        @inlinable
        public func toBeziers() -> [[Geometry.Bezier]] { beziers }

        /// The path as Béziers, one list for each subpath, a closed subpath with its closing line.
        @inlinable
        public var beziers: [[Geometry.Bezier]] { .init(path: self) }

        /// The union of the conservative boxes of the path's Béziers, in order, as `toBeziers()` gives them, a closing
        /// line included; nil when the first has no control points. Lines and Béziers are read in place, so no Bézier
        /// is made for them.
        @inlinable
        public var boundingBox: Geometry.Rectangle? {
            var box: Geometry.Rectangle?
            var started = false
            for subpath in subpaths {
                var last: Geometry.Point<2>?
                for segment in subpath.segments {
                    switch segment {
                    case .line(let line):
                        guard Self.include(Self.box(line.start, line.end), into: &box, started: &started) else { return nil }
                        last = line.end

                    case .bezier(let bezier):
                        guard Self.include(bezier.boundingBoxConservative, into: &box, started: &started) else { return nil }
                        last = bezier.end

                    case .arc, .ellipticalArc:
                        for bezier in segment.beziers {
                            guard Self.include(bezier.boundingBoxConservative, into: &box, started: &started) else { return nil }
                            last = bezier.end
                        }
                    }
                }
                if subpath.isClosed, let last, last != subpath.start {
                    guard Self.include(Self.box(last, subpath.start), into: &box, started: &started) else { return nil }
                }
            }
            return box
        }

        /// The conservative box of the line from `start` to `end`, as `Bezier.linear(from:to:)` has it.
        @inlinable
        static func box(_ start: Geometry.Point<2>, _ end: Geometry.Point<2>) -> Geometry.Rectangle {
            var minX = start.x
            var maxX = start.x
            var minY = start.y
            var maxY = start.y
            minX = .min(minX, end.x)
            maxX = .max(maxX, end.x)
            minY = .min(minY, end.y)
            maxY = .max(maxY, end.y)
            return Geometry.Rectangle(llx: minX, lly: minY, urx: maxX, ury: maxY)
        }

        /// Joins `next` to `box`; false when it is the path's first box and missing.
        @inlinable
        static func include(_ next: Geometry.Rectangle?, into box: inout Geometry.Rectangle?, started: inout Bool) -> Bool {
            defer { started = true }
            guard let next else { return started }
            box = box.map { $0.union(next) } ?? next
            return true
        }
    }

    extension Geometry.Path {

        @inlinable
        public static func polygon(vertices: [Geometry.Point<2>]) -> Self? {
            guard vertices.count >= 3 else { return nil }
            var segments: [Segment] = []
            for i in vertices.indices.dropLast() {
                segments.append(.line(.init(start: vertices[i], end: vertices[i + 1])))
            }
            return Self(subpaths: [
                .init(start: vertices[0], segments: segments, isClosed: true)
            ])
        }

        @inlinable
        public static func polyline(vertices: [Geometry.Point<2>]) -> Self? {
            guard vertices.count >= 2 else { return nil }
            var segments: [Segment] = []
            for i in vertices.indices.dropLast() {
                segments.append(.line(.init(start: vertices[i], end: vertices[i + 1])))
            }
            return Self(subpaths: [
                .init(start: vertices[0], segments: segments, isClosed: false)
            ])
        }
    }

    extension Geometry.Path where Scalar: BinaryFloatingPoint {

        /// A rectangle's border as one closed subpath, counterclockwise from its lower-left corner, with
        /// every corner a quarter circle of `radius`, held to half the shorter side.
        @inlinable
        public init(_ rectangle: Geometry.Rectangle, radius: Geometry.Radius = .quantized(0)) {
            self.init(rectangle, lowerLeft: radius, lowerRight: radius, upperRight: radius, upperLeft: radius)
        }

        /// A rectangle's border as one closed subpath, counterclockwise from its lower-left corner, with
        /// each corner a quarter circle of its own radius, held to half the shorter side. A corner whose
        /// radius is not positive, or not a number, is square.
        @inlinable
        public init(
            _ rectangle: Geometry.Rectangle,
            lowerLeft: Geometry.Radius,
            lowerRight: Geometry.Radius,
            upperRight: Geometry.Radius,
            upperLeft: Geometry.Radius
        ) {
            let left: Scalar = rectangle.llx.underlying
            let lower: Scalar = rectangle.lly.underlying
            let right: Scalar = rectangle.urx.underlying
            let upper: Scalar = rectangle.ury.underlying
            let limit: Scalar = Swift.min(right - left, upper - lower) / 2

            func held(_ radius: Geometry.Radius) -> Scalar {
                radius.underlying > 0 ? Swift.min(radius.underlying, limit) : 0
            }
            func at(_ x: Scalar, _ y: Scalar) -> Geometry.Point<2> {
                Geometry.Point(x: Geometry.X.quantized(x), y: Geometry.Y.quantized(y))
            }
            func side(_ start: Geometry.Point<2>, _ end: Geometry.Point<2>) -> Segment {
                .line(Geometry.Line.Segment(start: start, end: end))
            }

            let (ll, lr, ur, ul) = (held(lowerLeft), held(lowerRight), held(upperRight), held(upperLeft))
            let quarter: Angle.Radian.Value<Scalar> = .pi.half
            var segments: [Segment] = []
            func corner(_ x: Scalar, _ y: Scalar, _ round: Scalar, from start: Angle.Radian.Value<Scalar>) {
                guard round > 0 else { return }
                segments.append(.arc(.quadrant(center: at(x, y), radius: Geometry.Radius.quantized(round), start: start)))
            }
            segments.append(side(at(left + ll, lower), at(right - lr, lower)))
            corner(right - lr, lower + lr, lr, from: .zero - quarter)
            segments.append(side(at(right, lower + lr), at(right, upper - ur)))
            corner(right - ur, upper - ur, ur, from: .zero)
            segments.append(side(at(right - ur, upper), at(left + ul, upper)))
            corner(left + ul, upper - ul, ul, from: quarter)
            segments.append(side(at(left, upper - ul), at(left, lower + ll)))
            corner(left + ll, lower + ll, ll, from: quarter + quarter)
            self.init(subpaths: [Subpath(start: at(left + ll, lower), segments: segments, isClosed: true)])
        }

        @inlinable
        public init(_ circle: Geometry.Circle) {
            let right = Geometry.Point(x: Geometry.X.quantized(circle.center.x.underlying + circle.radius.underlying), y: circle.center.y)
            self.init(subpaths: [
                Subpath(
                    start: right,
                    segments: [.arc(.circle(center: circle.center, radius: circle.radius))],
                    isClosed: true
                )
            ])
        }

        /// The closed smooth curve through the vertices in order and back to the first: the uniform
        /// Catmull–Rom spline, one cubic Bézier from each vertex to the next, whose tangent at a vertex is
        /// half the chord from the vertex before it to the vertex after it. Nil for fewer than three vertices.
        @inlinable
        public static func loop(through vertices: [Geometry.Point<2>]) -> Self? {
            guard vertices.count >= 3 else { return nil }
            let next = Array(vertices.dropFirst() + vertices.prefix(1))
            let before = Array(vertices.suffix(1) + vertices.dropLast())
            let after = Array(next.dropFirst() + next.prefix(1))
            func at(_ x: Scalar, _ y: Scalar) -> Geometry.Point<2> { Geometry.Point<2>([x, y]) }
            let segments = zip(zip(before, vertices), zip(next, after)).map { pair, ahead -> Segment in
                let ((before, from), (to, after)) = (pair, ahead)
                return .bezier(
                    .cubic(
                        from: from,
                        control1: at(from[0] + (to[0] - before[0]) / 6, from[1] + (to[1] - before[1]) / 6),
                        control2: at(to[0] - (after[0] - from[0]) / 6, to[1] - (after[1] - from[1]) / 6),
                        to: to
                    )
                )
            }
            return Self(subpaths: [Subpath(start: vertices[0], segments: segments, isClosed: true)])
        }
    }

    extension Geometry.Path {

        @inlinable
        public func map<Result, E: Swift::Error>(
            _ transform: (Scalar) throws(E) -> Result
        ) throws(E) -> Geometry<Result, Space>.Path {
            .init(
                subpaths: try subpaths.map {
                    (
                        subpath: Geometry<Scalar, Space>.Path.Subpath
                    ) throws(E) -> Geometry<Result, Space>.Path.Subpath in
                    try subpath.map(transform)
                }
            )
        }
    }

    extension Geometry.Path where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public func transformed<Target>(
            by map: Matrix::Matrix<2, 3, Scalar>,
            to space: Target.Type
        ) -> Geometry<Scalar, Target>.Path {
            .init(subpaths: subpaths.map { $0.transformed(by: map, to: space) })
        }

        @inlinable
        public func transformed(by map: Matrix::Matrix<2, 3, Scalar>) -> Self {
            transformed(by: map, to: Space.self)
        }
    }

    extension Geometry.Path where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public func flattened(tolerance: Geometry.Length) throws(Error) -> Self {
            let allowance = tolerance.underlying
            guard allowance.isFinite, allowance > 0 else { throw .tolerance }
            return Self(subpaths: subpaths.map { $0.flattened(tolerance: allowance) })
        }
    }

    extension Geometry.Path where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public func winding(around point: Geometry.Point<2>) -> Direction::Direction.Winding.Number {
            let target = (x: point[0], y: point[1])
            guard target.x.isFinite, target.y.isFinite else { return .zero }
            var turns = 0
            for subpath in subpaths { turns += subpath.turns(around: target) }
            return Direction::Direction.Winding.Number(turns)
        }

        @inlinable
        public func contains(_ point: Geometry.Point<2>, rule: Direction::Direction.Winding.Rule) -> Bool {
            rule.contains(winding(around: point))
        }

        /// The points of a square lattice that the path holds under a rule: of cells `spacing` wide, cell
        /// (column, row) spanning column·spacing to (column + 1)·spacing in x and row·spacing to
        /// (row + 1)·spacing in y, the point of every cell that the path's bounding box meets and that
        /// `contains(_:rule:)` holds. A cell's point is `place(column, row)` of the way across and up it, its
        /// centre unless `place` says otherwise. The points come row by row in increasing y, each row in
        /// increasing x. A spacing that is not positive and finite, a path with no box, and a box more than
        /// 2³¹ cells from the origin give none.
        @inlinable
        public func lattice(
            spacing: Scalar,
            rule: Direction::Direction.Winding.Rule,
            place: (_ column: Int, _ row: Int) -> (x: Scalar, y: Scalar) = { _, _ in (0.5, 0.5) }
        ) -> [Geometry.Point<2>] {
            guard spacing > 0, spacing.isFinite, let box = boundingBox else { return [] }
            let low = (column: (box.llx.underlying / spacing).rounded(.down), row: (box.lly.underlying / spacing).rounded(.down))
            let high = (column: (box.urx.underlying / spacing).rounded(.down), row: (box.ury.underlying / spacing).rounded(.down))
            let reach: Scalar = 0x1p31
            guard abs(low.column) < reach, abs(low.row) < reach, abs(high.column) < reach, abs(high.row) < reach else { return [] }
            guard low.column <= high.column, low.row <= high.row else { return [] }
            var points: [Geometry.Point<2>] = []
            var row = Int(low.row)
            while row <= Int(high.row) {
                var column = Int(low.column)
                while column <= Int(high.column) {
                    let share = place(column, row)
                    let point = Geometry.Point<2>([(Scalar(column) + share.x) * spacing, (Scalar(row) + share.y) * spacing])
                    if contains(point, rule: rule) { points.append(point) }
                    column += 1
                }
                row += 1
            }
            return points
        }
    }

    extension Geometry.Path where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public func stroked(_ stroke: Stroke, tolerance: Geometry.Length) throws(Error) -> Self {
            let allowance = tolerance.underlying
            guard allowance.isFinite, allowance > 0 else { throw .tolerance }
            let width = stroke.width.underlying
            guard width.isFinite, width >= 0 else { throw .width }
            if case .miter(let limit) = stroke.join {
                guard limit.value.isFinite, limit.value >= 1 else { throw .limit }
            }
            var pieces: [Subpath] = []
            guard width > 0 else { return Self(subpaths: pieces) }
            for subpath in subpaths {
                subpath.outline(stroke, half: width / 2, tolerance: allowance, into: &pieces)
            }
            return Self(subpaths: pieces)
        }
    }

    extension Array where Element: RangeReplaceableCollection {

        @inlinable
        public init<Scalar: BinaryFloatingPoint & Numeric.Transcendental, Space>(
            path: Geometry<Scalar, Space>.Path
        ) where Element == [Geometry<Scalar, Space>.Bezier] {
            self = path.subpaths.map { subpath in
                var beziers = subpath.segments.flatMap { [Geometry<Scalar, Space>.Bezier](segment: $0) }
                if subpath.isClosed, let last = beziers.last?.end {
                    if last != subpath.start {
                        beziers.append(.linear(from: last, to: subpath.start))
                    }
                }
                return beziers
            }
        }
    }

#endif
