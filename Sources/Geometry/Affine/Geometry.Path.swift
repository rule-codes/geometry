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
    public import Magnitude

    extension Geometry where Scalar: BinaryFloatingPoint & Magnitude::Magnitude.Scalar {

        @frozen public struct Path {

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
            var count = 0
            for subpath in subpaths {
                for _ in subpath.segments.indices { count += 1 }
            }
            return count
        }
    }

    extension Geometry.Path where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public var beziers: [[Geometry.Bezier]] { .init(path: self) }

        @inlinable
        public var boundingBox: Geometry.Rectangle? {
            var box: Geometry.Rectangle?
            for subpath in subpaths {
                var last: Geometry.Point<2>?
                for segment in subpath.segments {
                    switch segment {
                    case .line(let line):
                        Self.include(Self.box(line.start, line.end), into: &box)
                        last = line.end

                    case .bezier(let bezier):
                        Self.include(bezier.boundingBoxConservative, into: &box)
                        last = bezier.end

                    case .arc(let arc):
                        guard let pieces = Geometry.arcPieces(sweep: arc.sweep.underlying, start: arc.start.underlying, end: arc.end.underlying) else {
                            continue
                        }
                        var angle = arc.start
                        for _ in stride(from: 0, to: pieces.count, by: 1) {
                            let next: Angle.Radian.Value<Scalar> = angle + Angle.Radian.Value(_unchecked: pieces.angle)
                            let corners = Geometry.arcCorners(arc, from: angle, to: next)
                            Self.include(Self.box(corners), into: &box)
                            last = corners.3
                            angle = next
                        }

                    case .ellipticalArc(let arc):
                        guard let pieces = Geometry.arcPieces(sweep: arc.sweep.underlying, start: arc.start.underlying, end: arc.end.underlying) else {
                            continue
                        }
                        var angle = arc.start
                        for _ in stride(from: 0, to: pieces.count, by: 1) {
                            let next: Angle.Radian.Value<Scalar> = angle + Angle.Radian.Value(_unchecked: pieces.angle)
                            let corners = Geometry.ellipticalArcCorners(arc, from: angle, to: next)
                            Self.include(Self.box(corners), into: &box)
                            last = corners.3
                            angle = next
                        }
                    }
                }
                if subpath.isClosed, let last, last != subpath.start {
                    Self.include(Self.box(last, subpath.start), into: &box)
                }
            }
            return box
        }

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

        @inlinable
        static func box(
            _ corners: (Geometry.Point<2>, Geometry.Point<2>, Geometry.Point<2>, Geometry.Point<2>)
        ) -> Geometry.Rectangle {
            var minX = corners.0.x
            var maxX = corners.0.x
            var minY = corners.0.y
            var maxY = corners.0.y
            func include(_ point: Geometry.Point<2>) {
                minX = .min(minX, point.x)
                maxX = .max(maxX, point.x)
                minY = .min(minY, point.y)
                maxY = .max(maxY, point.y)
            }
            include(corners.1)
            include(corners.2)
            include(corners.3)
            return Geometry.Rectangle(llx: minX, lly: minY, urx: maxX, ury: maxY)
        }

        @inlinable
        static func include(_ next: Geometry.Rectangle, into box: inout Geometry.Rectangle?) {
            box = box.map { $0.union(next) } ?? next
        }
    }

    extension Geometry.Path {

        @inlinable
        public static func polygon(vertices: [Geometry.Point<2>]) -> Self? {
            guard vertices.count >= 3 else { return nil }
            return Self(subpaths: [
                .init(start: vertices[0], segments: Self.lines(through: vertices), isClosed: true)
            ])
        }

        @inlinable
        public static func polyline(vertices: [Geometry.Point<2>]) -> Self? {
            guard vertices.count >= 2 else { return nil }
            return Self(subpaths: [
                .init(start: vertices[0], segments: Self.lines(through: vertices), isClosed: false)
            ])
        }

        @inlinable
        static func lines(through vertices: [Geometry.Point<2>]) -> [Segment] {
            zip(vertices, vertices.dropFirst()).map { start, end in .line(.init(start: start, end: end)) }
        }
    }

    extension Geometry.Path where Scalar: BinaryFloatingPoint {

        @inlinable
        public init(_ rectangle: Geometry.Rectangle, radius: Geometry.Radius = .quantized(0)) {
            self.init(rectangle, lowerLeft: radius, lowerRight: radius, upperRight: radius, upperLeft: radius)
        }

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
                .line(Geometry.LineSegment(start: start, end: end))
            }

            let (ll, lr, ur, ul) = (held(lowerLeft), held(lowerRight), held(upperRight), held(upperLeft))
            let quarter: Angle.Radian.Value<Scalar> = .pi.half
            var segments: [Segment] = []
            segments.reserveCapacity(8)
            func corner(_ x: Scalar, _ y: Scalar, _ round: Scalar, from start: Angle.Radian.Value<Scalar>) {
                guard round > 0 else { return }
                if let arc = Geometry.Arc.quadrant(center: at(x, y), radius: Geometry.Radius.quantized(round), start: start) {
                    segments.append(.arc(arc))
                }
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
        static func interval(
            from start: Angle.Radian.Value<Scalar>,
            through amount: Angle.Radian.Value<Scalar>
        ) -> Angle.Sweep<Scalar>? {
            do {
                return try Angle.Sweep(start: start, amount: amount)
            } catch {
                return nil
            }
        }

        @inlinable
        public init(_ circle: Geometry.Circle) {
            let right = Geometry.Point(x: Geometry.X.quantized(circle.center.x.underlying + circle.radius.value), y: circle.center.y)
            var subpaths: [Subpath] = []
            if let turn = Self.interval(from: .zero, through: .pi.two) {
                let arc = Geometry.Arc(center: circle.center, radius: circle.radius, interval: turn)
                subpaths.append(Subpath(start: right, segments: [.arc(arc)], isClosed: true))
            }
            self.init(subpaths: subpaths)
        }

        @inlinable
        public static func loop(through vertices: [Geometry.Point<2>]) -> Self? {
            guard vertices.count >= 3, var before = vertices.last else { return nil }
            func at(_ x: Scalar, _ y: Scalar) -> Geometry.Point<2> { Geometry.Point<2>([x, y]) }
            var (from, to) = (vertices[0], vertices[1])
            var segments: [Segment] = []
            segments.reserveCapacity(vertices.count)
            func side(before after: Geometry.Point<2>) {
                segments.append(
                    .bezier(
                        .cubic(
                            from: from,
                            control1: at(from[0] + (to[0] - before[0]) / 6, from[1] + (to[1] - before[1]) / 6),
                            control2: at(to[0] - (after[0] - from[0]) / 6, to[1] - (after[1] - from[1]) / 6),
                            to: to
                        )
                    )
                )
                (before, from, to) = (from, to, after)
            }
            for after in vertices.dropFirst(2) { side(before: after) }
            side(before: vertices[0])
            side(before: vertices[1])
            return Self(subpaths: [Subpath(start: vertices[0], segments: segments, isClosed: true)])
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
            var winding = Winding(around: target)
            for subpath in subpaths { winding.add(subpath) }
            return Direction::Direction.Winding.Number(exactly: winding.turns)
        }

        @inlinable
        public func contains(_ point: Geometry.Point<2>, rule: Direction::Direction.Winding.Rule) -> Bool {
            rule.contains(winding(around: point))
        }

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
            guard low.column.magnitude < reach, low.row.magnitude < reach, high.column.magnitude < reach, high.row.magnitude < reach,
                let left = Int(exactly: low.column), let right = Int(exactly: high.column), left <= right,
                let bottom = Int(exactly: low.row), let top = Int(exactly: high.row), bottom <= top
            else { return [] }
            var points: [Geometry.Point<2>] = []
            for row in bottom...top {
                for column in left...right {
                    let share = place(column, row)
                    let point = Geometry.Point<2>([(Scalar(column) + share.x) * spacing, (Scalar(row) + share.y) * spacing])
                    if contains(point, rule: rule) { points.append(point) }
                }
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
            try stroke.check()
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
                var count = 1
                for segment in subpath.segments { count &+= [Geometry<Scalar, Space>.Bezier].count(of: segment) }
                var beziers: [Geometry<Scalar, Space>.Bezier] = []
                beziers.reserveCapacity(count)
                for segment in subpath.segments { beziers.append(segment: segment) }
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
