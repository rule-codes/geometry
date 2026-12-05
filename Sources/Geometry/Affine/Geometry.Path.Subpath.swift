#if Affine
    public import Cardinal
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

        public struct Subpath {

            public var start: Geometry.Point<2>

            public var segments: [Segment]

            public var isClosed: Bool

            @inlinable
            public init(
                start: consuming Geometry.Point<2>,
                segments: consuming [Segment],
                isClosed: Bool = false
            ) {
                self.start = start
                self.segments = segments
                self.isClosed = isClosed
            }
        }
    }

    extension Geometry.Path.Subpath: Sendable where Scalar: Sendable {}
    extension Geometry.Path.Subpath: Equatable where Scalar: Equatable {}
    extension Geometry.Path.Subpath: Hashable where Scalar: Hashable {}

    #if !hasFeature(Embedded)
        extension Geometry.Path.Subpath: Codable where Scalar: Codable {
            private enum CodingKeys: String, CodingKey {
                case start = "startPoint"
                case segments, isClosed
            }
        }
    #endif

    extension Geometry.Path.Subpath {

        @available(*, deprecated, renamed: "init(start:segments:isClosed:)")
        @inlinable
        public init(
            startPoint: consuming Geometry.Point<2>,
            segments: consuming [Geometry.Path.Segment],
            isClosed: Bool = false
        ) {
            self.start = startPoint
            self.segments = segments
            self.isClosed = isClosed
        }

        @available(*, deprecated, renamed: "start")
        @inlinable
        public var startPoint: Geometry.Point<2> {
            get { start }
            set { start = newValue }
        }
    }

    extension Geometry.Path.Subpath {

        @inlinable
        public var isEmpty: Bool { segments.isEmpty }
    }

    extension Geometry.Path.Subpath where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @available(*, deprecated, renamed: "end")
        @inlinable
        public var endPoint: Geometry.Point<2>? { end }

        @inlinable
        public var end: Geometry.Point<2>? {
            segments.last?.end ?? start
        }
    }

    extension Geometry.Path.Subpath where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @available(*, deprecated, message: "rewrite: length(bezierSegments: Cardinal(UInt(clamping: $0)))")
        @_disfavoredOverload
        @inlinable
        public func length(bezierSegments: Int) -> Geometry.ArcLength {
            length(bezierSegments: Cardinal(UInt(clamping: bezierSegments)))
        }

        /// The length of the subpath, its closing line included: each Bézier and elliptical arc measured as a
        /// polyline of `bezierSegments` pieces, each circular arc exactly.
        @inlinable
        public func length(bezierSegments: Cardinal = 100) -> Geometry.ArcLength {
            var total: Geometry.ArcLength = .zero
            for segment in segments {
                switch segment {
                case .line(let seg):
                    total += Geometry.length(of: seg)

                case .bezier(let bez):
                    total += bez.length(segments: bezierSegments)

                case .arc(let arc):
                    total += arc.length

                case .ellipticalArc(let arc):
                    total += arc.length(segments: bezierSegments)
                }
            }
            if isClosed, let end, end != start {
                total += end.distance(to: start)
            }
            return total
        }
    }

    extension Geometry.Path.Subpath {

        @inlinable
        public func map<Result, E: Swift::Error>(
            _ transform: (Scalar) throws(E) -> Result
        ) throws(E) -> Geometry<Result, Space>.Path.Subpath {
            .init(
                start: try start.map(transform),
                segments: try segments.map {
                    (
                        segment: Geometry<Scalar, Space>.Path.Segment
                    ) throws(E) -> Geometry<Result, Space>.Path.Segment in
                    try segment.map(transform)
                },
                isClosed: isClosed
            )
        }
    }

    extension Geometry.Path.Subpath where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public func transformed<Target>(
            by map: Matrix::Matrix<2, 3, Scalar>,
            to space: Target.Type
        ) -> Geometry<Scalar, Target>.Path.Subpath {
            .init(
                start: start.transformed(by: map, to: space),
                segments: segments.map { $0.transformed(by: map, to: space) },
                isClosed: isClosed
            )
        }

        @inlinable
        public func transformed(by map: Matrix::Matrix<2, 3, Scalar>) -> Self {
            transformed(by: map, to: Space.self)
        }
    }

    extension Geometry.Path.Subpath where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        /// The subpath as one continuous run of vertices, curves made straight to within `tolerance`.
        ///
        /// `smooth` marks a vertex that flattening put inside a curve; every other vertex is a corner of the path.
        @inlinable
        func polyline(tolerance: Scalar) -> [(x: Scalar, y: Scalar, smooth: Bool)] {
            var result: [(x: Scalar, y: Scalar, smooth: Bool)] = [(start[0], start[1], false)]

            func bridge(to point: (x: Scalar, y: Scalar)) {
                guard let last = result.last else { return }
                let gap = (x: point.x - last.x, y: point.y - last.y)
                if (gap.x * gap.x + gap.y * gap.y).squareRoot() > tolerance {
                    result.append((point.x, point.y, false))
                }
            }

            func run(along arc: Geometry.Ellipse.Arc) {
                guard let steps = arc.steps(tolerance: tolerance) else { return }
                let frame = arc.frame
                let start = arc.start.underlying
                let sweep = arc.sweep.underlying
                func point(at angle: Scalar) -> (x: Scalar, y: Scalar) {
                    let cosine = Scalar.cos(angle)
                    let sine = Scalar.sin(angle)
                    return (
                        frame.center.x + frame.major.x * cosine + frame.minor.x * sine,
                        frame.center.y + frame.major.y * cosine + frame.minor.y * sine
                    )
                }
                bridge(to: point(at: start))
                var step = 1
                while step < steps {
                    let inside = point(at: start + sweep * Scalar(step) / Scalar(steps))
                    result.append((inside.x, inside.y, true))
                    step += 1
                }
                let end = point(at: arc.end.underlying)
                result.append((end.x, end.y, false))
            }

            for segment in segments {
                switch segment {
                case .line(let line):
                    bridge(to: (line.start[0], line.start[1]))
                    result.append((line.end[0], line.end[1], false))

                case .bezier(let bezier):
                    let points = bezier.controlPoints.map { (x: $0[0], y: $0[1]) }
                    guard points.count > 1, let first = points.first, let last = points.last else { continue }
                    bridge(to: first)
                    if points.allSatisfy({ $0.x.isFinite && $0.y.isFinite }) {
                        Geometry.Bezier.flatten(points, tolerance: tolerance, depth: 16, into: &result)
                    }
                    result.append((last.x, last.y, false))

                case .arc(let arc):
                    run(along: Geometry.Ellipse.Arc(arc))

                case .ellipticalArc(let arc):
                    run(along: arc)
                }
            }
            return result
        }

        @inlinable
        func flattened(tolerance: Scalar) -> Self {
            var lines: [Geometry.Path.Segment] = []
            var previous = start
            for vertex in polyline(tolerance: tolerance).dropFirst() {
                let next = Geometry.Point<2>([vertex.x, vertex.y])
                lines.append(.line(.init(start: previous, end: next)))
                previous = next
            }
            return Self(start: start, segments: lines, isClosed: isClosed)
        }
    }

    extension Geometry.Path.Subpath where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        /// The signed number of times the subpath, closed by a straight line, turns around a finite point.
        ///
        /// A piece of a curve is replaced by its chord once the point is outside the box around it: for a Bézier
        /// curve the box around its control points, for an arc the box around its two ends and the point where
        /// the tangents at those ends meet.
        @inlinable
        func turns(around target: (x: Scalar, y: Scalar)) -> Int {
            var turns = 0
            let first = (x: start[0], y: start[1])
            var current = first

            func edge(to next: (x: Scalar, y: Scalar)) {
                let side = (next.x - current.x) * (target.y - current.y) - (target.x - current.x) * (next.y - current.y)
                if current.y <= target.y {
                    if next.y > target.y, side > 0 { turns += 1 }
                } else if next.y <= target.y, side < 0 {
                    turns -= 1
                }
                current = next
            }

            /// Whether the target lies outside the box around the points, or the box is a single point.
            func clears(_ points: [(x: Scalar, y: Scalar)]) -> Bool {
                guard var low = points.first else { return true }
                var high = low
                for point in points {
                    low = (min(low.x, point.x), min(low.y, point.y))
                    high = (max(high.x, point.x), max(high.y, point.y))
                }
                if low.x == high.x, low.y == high.y { return true }
                return target.x < low.x || target.x > high.x || target.y < low.y || target.y > high.y
            }

            func walk(_ points: [(x: Scalar, y: Scalar)], depth: Int) {
                guard let last = points.last else { return }
                if depth == 0 || clears(points) {
                    edge(to: last)
                    return
                }
                let halves = Geometry.Bezier.split(points)
                walk(halves.left, depth: depth - 1)
                walk(halves.right, depth: depth - 1)
            }

            func run(along arc: Geometry.Ellipse.Arc) {
                guard let quarters = arc.quarters else { return }
                let frame = arc.frame
                let start = arc.start.underlying
                let sweep = arc.sweep.underlying
                func point(at angle: Scalar, over scale: Scalar = 1) -> (x: Scalar, y: Scalar) {
                    let cosine = Scalar.cos(angle) / scale
                    let sine = Scalar.sin(angle) / scale
                    return (
                        frame.center.x + frame.major.x * cosine + frame.minor.x * sine,
                        frame.center.y + frame.major.y * cosine + frame.minor.y * sine
                    )
                }
                func piece(from: Scalar, to: Scalar, depth: Int) {
                    let end = point(at: to)
                    let middle = from / 2 + to / 2
                    let corner = point(at: middle, over: Scalar.cos((to - from) / 2))
                    if depth == 0 || clears([current, corner, end]) {
                        edge(to: end)
                        return
                    }
                    piece(from: from, to: middle, depth: depth - 1)
                    piece(from: middle, to: to, depth: depth - 1)
                }
                edge(to: point(at: start))
                var index = 0
                while index < quarters {
                    let from = index == 0 ? start : start + sweep * Scalar(index) / Scalar(quarters)
                    let to = index + 1 == quarters ? arc.end.underlying : start + sweep * Scalar(index + 1) / Scalar(quarters)
                    piece(from: from, to: to, depth: 32)
                    index += 1
                }
            }

            for segment in segments {
                switch segment {
                case .line(let line):
                    edge(to: (line.start[0], line.start[1]))
                    edge(to: (line.end[0], line.end[1]))

                case .bezier(let bezier):
                    let points = bezier.controlPoints.map { (x: $0[0], y: $0[1]) }
                    guard points.count > 1, let first = points.first, let last = points.last else { continue }
                    edge(to: first)
                    if points.allSatisfy({ $0.x.isFinite && $0.y.isFinite }) {
                        walk(points, depth: 32)
                    } else {
                        edge(to: last)
                    }

                case .arc(let arc):
                    run(along: Geometry.Ellipse.Arc(arc))

                case .ellipticalArc(let arc):
                    run(along: arc)
                }
            }
            edge(to: first)
            return turns
        }
    }

    extension Geometry.Path.Subpath where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        /// A closed counterclockwise or clockwise run of straight lines through the corners, as given.
        @inlinable
        static func ring(_ corners: [(x: Scalar, y: Scalar)]) -> Self {
            let points = corners.map { Geometry.Point<2>([$0.x, $0.y]) }
            var lines: [Geometry.Path.Segment] = []
            for index in points.indices.dropFirst() {
                lines.append(.line(.init(start: points[index - 1], end: points[index])))
            }
            return Self(start: points[0], segments: lines, isClosed: true)
        }

        /// The pie slice around `center` that starts at `angle` and sweeps counterclockwise.
        @inlinable
        static func sector(
            center: (x: Scalar, y: Scalar),
            radius: Scalar,
            from angle: Scalar,
            sweep: Scalar
        ) -> Self {
            let middle = Geometry.Point<2>([center.x, center.y])
            let arc = Geometry.Arc(
                center: middle,
                radius: Geometry.Radius.quantized(radius),
                start: Angle.Radian.Value(_unchecked: angle),
                end: Angle.Radian.Value(_unchecked: angle + sweep)
            )
            return Self(
                start: middle,
                segments: [.line(.init(start: middle, end: arc.point(at: 0))), .arc(arc)],
                isClosed: true
            )
        }

        /// Appends the closed counterclockwise pieces whose union is this subpath stroked.
        ///
        /// The left normal of a direction is (−y, x). The body of a straight run goes out along its right side and
        /// back along its left. A left turn opens the gap a join fills on the right side, a right turn on the left.
        @inlinable
        func outline(
            _ stroke: Geometry.Path.Stroke,
            half: Scalar,
            tolerance: Scalar,
            into pieces: inout [Self]
        ) {
            guard !segments.isEmpty else { return }

            var vertices: [(x: Scalar, y: Scalar, smooth: Bool)] = []
            for vertex in polyline(tolerance: tolerance) {
                guard let last = vertices.last else {
                    vertices.append(vertex)
                    continue
                }
                let gap = (x: vertex.x - last.x, y: vertex.y - last.y)
                let length = (gap.x * gap.x + gap.y * gap.y).squareRoot()
                if length > 0, length.isFinite { vertices.append(vertex) }
            }
            if isClosed, vertices.count > 1, let first = vertices.first, let last = vertices.last {
                let gap = (x: first.x - last.x, y: first.y - last.y)
                if !((gap.x * gap.x + gap.y * gap.y).squareRoot() > tolerance) { vertices.removeLast() }
            }
            guard let first = vertices.first, let last = vertices.last else { return }

            guard vertices.count > 1 else {
                switch stroke.cap {
                case .butt:
                    break

                case .round:
                    let center = Geometry.Point<2>([first.x, first.y])
                    let circle = Geometry.Arc.circle(center: center, radius: Geometry.Radius.quantized(half))
                    pieces.append(Self(start: circle.point(at: 0), segments: [.arc(circle)], isClosed: true))

                case .square:
                    pieces.append(
                        Self.ring([
                            (first.x - half, first.y - half), (first.x + half, first.y - half),
                            (first.x + half, first.y + half), (first.x - half, first.y + half),
                        ])
                    )
                }
                return
            }

            let count = vertices.count
            let edges = isClosed ? count : count - 1
            var directions: [(x: Scalar, y: Scalar)] = []
            for index in vertices.indices.prefix(edges) {
                let from = vertices[index]
                let to = vertices[(index + 1) % count]
                let gap = (x: to.x - from.x, y: to.y - from.y)
                let length = (gap.x * gap.x + gap.y * gap.y).squareRoot()
                directions.append((gap.x / length, gap.y / length))
                let offset = (x: -gap.y / length * half, y: gap.x / length * half)
                pieces.append(
                    Self.ring([
                        (from.x - offset.x, from.y - offset.y), (to.x - offset.x, to.y - offset.y),
                        (to.x + offset.x, to.y + offset.y), (from.x + offset.x, from.y + offset.y),
                    ])
                )
            }

            for index in vertices.indices {
                if !isClosed, index == 0 || index == count - 1 { continue }
                let vertex = vertices[index]
                let incoming = directions[(index + edges - 1) % edges]
                let outgoing = directions[index % edges]
                let cross = incoming.x * outgoing.y - incoming.y * outgoing.x
                let dot = incoming.x * outgoing.x + incoming.y * outgoing.y
                let turn = Scalar.atan2(cross, dot)
                guard turn != 0 else { continue }
                let side: Scalar = turn > 0 ? -1 : 1
                let before = (x: -incoming.y * side, y: incoming.x * side)
                let after = (x: -outgoing.y * side, y: outgoing.x * side)
                let opening = turn > 0 ? before : after
                let join: Geometry.Path.Stroke.Join = vertex.smooth ? .round : stroke.join
                switch join {
                case .round:
                    pieces.append(
                        Self.sector(
                            center: (vertex.x, vertex.y),
                            radius: half,
                            from: Scalar.atan2(opening.y, opening.x),
                            sweep: abs(turn)
                        )
                    )

                case .bevel, .miter:
                    let one = (x: vertex.x + before.x * half, y: vertex.y + before.y * half)
                    let two = (x: vertex.x + after.x * half, y: vertex.y + after.y * half)
                    var corners = [(x: vertex.x, y: vertex.y), turn > 0 ? one : two]
                    if case .miter(let limit) = join, limit.value * ((1 + dot) / 2).squareRoot() >= 1 {
                        let reach = half / (1 + dot)
                        corners.append(
                            (vertex.x + (before.x + after.x) * reach, vertex.y + (before.y + after.y) * reach)
                        )
                    }
                    corners.append(turn > 0 ? two : one)
                    pieces.append(Self.ring(corners))
                }
            }

            guard !isClosed, let leading = directions.first, let trailing = directions.last else { return }
            switch stroke.cap {
            case .butt:
                break

            case .round:
                pieces.append(
                    Self.sector(
                        center: (first.x, first.y),
                        radius: half,
                        from: Scalar.atan2(leading.x, -leading.y),
                        sweep: Scalar.pi
                    )
                )
                pieces.append(
                    Self.sector(
                        center: (last.x, last.y),
                        radius: half,
                        from: Scalar.atan2(-trailing.x, trailing.y),
                        sweep: Scalar.pi
                    )
                )

            case .square:
                let back = (x: leading.x * half, y: leading.y * half)
                let forth = (x: trailing.x * half, y: trailing.y * half)
                pieces.append(
                    Self.ring([
                        (first.x + back.y, first.y - back.x), (first.x - back.y, first.y + back.x),
                        (first.x - back.y - back.x, first.y + back.x - back.y),
                        (first.x + back.y - back.x, first.y - back.x - back.y),
                    ])
                )
                pieces.append(
                    Self.ring([
                        (last.x + forth.y, last.y - forth.x), (last.x + forth.y + forth.x, last.y - forth.x + forth.y),
                        (last.x - forth.y + forth.x, last.y + forth.x + forth.y), (last.x - forth.y, last.y + forth.x),
                    ])
                )
            }
        }
    }

#endif
