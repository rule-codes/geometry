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

        @frozen public struct Subpath {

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

        @inlinable
        public var isEmpty: Bool { segments.isEmpty }
    }

    extension Geometry.Path.Subpath where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public var end: Geometry.Point<2>? {
            segments.last?.end ?? start
        }
    }

    extension Geometry.Path.Subpath where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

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

        @inlinable
        func steps(tolerance: Scalar) -> Int {
            var total = 0
            for segment in segments {
                switch segment {
                case .line, .bezier:
                    total += 1

                case .arc(let arc):
                    total += Geometry.Ellipse.Arc(arc).steps(tolerance: tolerance) ?? 0

                case .ellipticalArc(let arc):
                    total += arc.steps(tolerance: tolerance) ?? 0
                }
            }
            return total
        }

        @inlinable
        func polyline(tolerance: Scalar) -> [(x: Scalar, y: Scalar, smooth: Bool)] {
            var result: [(x: Scalar, y: Scalar, smooth: Bool)] = []
            result.reserveCapacity(steps(tolerance: tolerance) + 1)
            result.append((start[0], start[1], false))
            vertices(tolerance: tolerance) { result.append($0) }
            return result
        }

        @inlinable
        func vertices(tolerance: Scalar, _ visit: ((x: Scalar, y: Scalar, smooth: Bool)) -> Void) {
            var last = (x: start[0], y: start[1])

            func add(_ vertex: (x: Scalar, y: Scalar, smooth: Bool)) {
                last = (vertex.x, vertex.y)
                visit(vertex)
            }

            func bridge(to point: (x: Scalar, y: Scalar)) {
                let gap = (x: point.x - last.x, y: point.y - last.y)
                if (gap.x * gap.x + gap.y * gap.y).squareRoot() > tolerance {
                    add((point.x, point.y, false))
                }
            }

            for segment in segments {
                switch segment {
                case .line(let line):
                    bridge(to: (line.start[0], line.start[1]))
                    add((line.end[0], line.end[1], false))

                case .bezier(let bezier):
                    let points = bezier.controlPoints.map { (x: $0[0], y: $0[1]) }
                    guard points.count > 1, let first = points.first, let end = points.last else { continue }
                    bridge(to: first)
                    if points.allSatisfy({ $0.x.isFinite && $0.y.isFinite }) {
                        Geometry.Bezier.flatten(points, tolerance: tolerance, depth: 16, into: visit)
                    }
                    add((end.x, end.y, false))

                case .arc(let arc):
                    Self.trace(Geometry.Ellipse.Arc(arc), tolerance: tolerance, after: &last, into: visit)

                case .ellipticalArc(let arc):
                    Self.trace(arc, tolerance: tolerance, after: &last, into: visit)
                }
            }
        }

        @inlinable
        static func trace(
            _ arc: Geometry.Ellipse.Arc,
            tolerance: Scalar,
            after last: inout (x: Scalar, y: Scalar),
            into visit: ((x: Scalar, y: Scalar, smooth: Bool)) -> Void
        ) {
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
            let first = point(at: start)
            let gap = (x: first.x - last.x, y: first.y - last.y)
            if (gap.x * gap.x + gap.y * gap.y).squareRoot() > tolerance { visit((first.x, first.y, false)) }
            var step = 1
            while step < steps {
                let inside = point(at: start + sweep * Scalar(step) / Scalar(steps))
                visit((inside.x, inside.y, true))
                step += 1
            }
            let end = point(at: arc.end.underlying)
            visit((end.x, end.y, false))
            last = end
        }

        @inlinable
        func flattened(tolerance: Scalar) -> Self {
            var lines: [Geometry.Path.Segment] = []
            lines.reserveCapacity(steps(tolerance: tolerance))
            var previous = start
            vertices(tolerance: tolerance) { vertex in
                let next = Geometry.Point<2>([vertex.x, vertex.y])
                lines.append(.line(.init(start: previous, end: next)))
                previous = next
            }
            return Self(start: start, segments: lines, isClosed: isClosed)
        }
    }

    extension Geometry.Path.Subpath where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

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
                let halves = Geometry.Bezier.halves(points)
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

        @inlinable
        static func ring(_ corners: [(x: Scalar, y: Scalar)]) -> Self {
            let start = Geometry.Point<2>([corners[0].x, corners[0].y])
            var lines: [Geometry.Path.Segment] = []
            lines.reserveCapacity(corners.indices.dropFirst().count)
            var previous = start
            for corner in corners.dropFirst() {
                let point = Geometry.Point<2>([corner.x, corner.y])
                lines.append(.line(.init(start: previous, end: point)))
                previous = point
            }
            return Self(start: start, segments: lines, isClosed: true)
        }

        @inlinable
        static func sector(
            center: (x: Scalar, y: Scalar),
            radius: Scalar,
            from angle: Scalar,
            sweep: Scalar
        ) -> Self {
            let middle = Geometry.Point<2>([center.x, center.y])
            guard
                let arc = Geometry.Arc(
                    center: middle,
                    radius: Geometry.Radius.quantized(radius),
                    start: Angle.Radian.Value(_unchecked: angle),
                    end: Angle.Radian.Value(_unchecked: angle + sweep)
                )
            else { return Self(start: middle, segments: [], isClosed: true) }
            return Self(
                start: middle,
                segments: [.line(.init(start: middle, end: arc.point(at: 0))), .arc(arc)],
                isClosed: true
            )
        }

        @inlinable
        static func corner(
            _ vertex: (x: Scalar, y: Scalar, smooth: Bool),
            _ incoming: (x: Scalar, y: Scalar),
            _ outgoing: (x: Scalar, y: Scalar),
            outward side: Scalar,
            half: Scalar,
            join: Geometry.Path.Stroke.Join,
            cut: Geometry.Path.Stroke.Cut
        ) -> [(x: Scalar, y: Scalar)] {
            let before = (x: -incoming.y * side, y: incoming.x * side)
            let after = (x: -outgoing.y * side, y: outgoing.x * side)
            let one = (x: vertex.x + before.x * half, y: vertex.y + before.y * half)
            let two = (x: vertex.x + after.x * half, y: vertex.y + after.y * half)
            guard case .miter(let limit) = join else { return [one, two] }
            let dot = incoming.x * outgoing.x + incoming.y * outgoing.y
            if limit.value * ((1 + dot) / 2).squareRoot() >= 1 {
                let reach = half / (1 + dot)
                return [one, (vertex.x + (before.x + after.x) * reach, vertex.y + (before.y + after.y) * reach), two]
            }
            guard cut == .tangent else { return [one, two] }
            let quarter = Scalar.atan2(abs(incoming.x * outgoing.y - incoming.y * outgoing.x), dot) / 4
            let advance = half * Scalar.sin(quarter) / Scalar.cos(quarter)
            return [
                one,
                (one.x + incoming.x * advance, one.y + incoming.y * advance),
                (two.x - outgoing.x * advance, two.y - outgoing.y * advance),
                two,
            ]
        }

        @inlinable
        static func convex(
            _ ring: [(x: Scalar, y: Scalar, smooth: Bool)],
            left shift: Scalar,
            _ stroke: Geometry.Path.Stroke
        ) -> [(x: Scalar, y: Scalar, smooth: Bool)]? {
            func turn(_ one: Int, _ two: Int, _ three: Int) -> Scalar {
                let (a, b, c) = (ring[one], ring[two], ring[three])
                return (b.x - a.x) * (c.y - b.y) - (b.y - a.y) * (c.x - b.x)
            }
            var count = ring.count
            while count > 1, ring[count - 1].x == ring[0].x, ring[count - 1].y == ring[0].y { count -= 1 }
            guard count > 2, shift > 0 || (shift < 0 && !ring.contains(where: { $0.smooth })) else { return nil }
            let isReversed = turn(count - 1, 0, 1) < 0
            for index in 0..<count {
                let local = turn((index + count - 1) % count, index, (index + 1) % count)
                let wide = index > 0 && index < count - 1 ? turn(0, index, index + 1) : local
                guard isReversed ? local < 0 && wide < 0 : local > 0 && wide > 0 else { return nil }
            }
            if case .round = stroke.join, shift < 0 { return nil }
            func place(_ index: Int) -> (x: Scalar, y: Scalar, smooth: Bool) {
                ring[isReversed ? count - 1 - index % count : index % count]
            }
            let directions = (0..<count).map { index in
                let (from, to) = (place(index), place(index + 1))
                let gap = (x: to.x - from.x, y: to.y - from.y)
                let length = (gap.x * gap.x + gap.y * gap.y).squareRoot()
                return (x: gap.x / length, y: gap.y / length)
            }
            var result: [(x: Scalar, y: Scalar, smooth: Bool)] = []
            result.reserveCapacity(shift > 0 ? count : 2 * count)
            for index in 0..<count {
                let (vertex, incoming, outgoing) = (place(index), directions[(index + count - 1) % count], directions[index])
                if shift < 0 {
                    let corners = corner(vertex, incoming, outgoing, outward: -1, half: -shift, join: stroke.join, cut: stroke.cut)
                    let ends = corners.count == 2 ? corners[...] : corners.dropFirst().dropLast()
                    for corner in ends { result.append((corner.x, corner.y, false)) }
                } else {
                    let reach = shift / (1 + incoming.x * outgoing.x + incoming.y * outgoing.y)
                    result.append(
                        (vertex.x - (incoming.y + outgoing.y) * reach, vertex.y + (incoming.x + outgoing.x) * reach, vertex.smooth)
                    )
                }
            }
            if shift > 0 {
                for index in 0..<count {
                    let (from, to) = (result[index], result[(index + 1) % count])
                    guard (to.x - from.x) * directions[index].x + (to.y - from.y) * directions[index].y > 0 else { return nil }
                }
            }
            guard let first = result.indices.min(by: { (result[$0].x, result[$0].y) < (result[$1].x, result[$1].y) }) else { return nil }
            return Array(result[first...] + result[..<first])
        }

        @inlinable
        static func moved(
            _ loop: [(x: Scalar, y: Scalar, smooth: Bool)],
            left shift: Scalar,
            _ stroke: Geometry.Path.Stroke,
            tolerance: Scalar
        ) -> [(x: Scalar, y: Scalar, smooth: Bool)] {
            let count = loop.count
            let half = abs(shift)
            let side: Scalar = shift < 0 ? -1 : 1
            let directions = loop.indices.map { index in
                let (from, to) = (loop[index], loop[(index + 1) % count])
                let gap = (x: to.x - from.x, y: to.y - from.y)
                let length = (gap.x * gap.x + gap.y * gap.y).squareRoot()
                return (x: gap.x / length, y: gap.y / length)
            }
            let first = directions[count - 1]
            var pen = (x: loop[0].x - first.y * shift, y: loop[0].y + first.x * shift)
            var last = pen
            var vertices: [(x: Scalar, y: Scalar, smooth: Bool)] = []
            vertices.reserveCapacity(4 * count + 1)
            vertices.append((pen.x, pen.y, false))
            func line(to place: (x: Scalar, y: Scalar)) {
                let gap = (x: pen.x - last.x, y: pen.y - last.y)
                if (gap.x * gap.x + gap.y * gap.y).squareRoot() > tolerance { vertices.append((pen.x, pen.y, false)) }
                vertices.append((place.x, place.y, false))
                pen = place
                last = place
            }
            for index in loop.indices {
                let vertex = loop[index]
                let (incoming, outgoing) = (directions[(index + count - 1) % count], directions[index])
                let turn = Scalar.atan2(
                    incoming.x * outgoing.y - incoming.y * outgoing.x,
                    incoming.x * outgoing.x + incoming.y * outgoing.y
                )
                let end = (x: vertex.x - incoming.y * shift, y: vertex.y + incoming.x * shift)
                let next = (x: vertex.x - outgoing.y * shift, y: vertex.y + outgoing.x * shift)
                line(to: end)
                guard turn != 0 else { continue }
                guard turn * shift < 0 else {
                    line(to: (vertex.x, vertex.y))
                    line(to: next)
                    continue
                }
                let join: Geometry.Path.Stroke.Join = vertex.smooth ? .round : stroke.join
                if case .round = join {
                    let angle = Scalar.atan2(end.y - vertex.y, end.x - vertex.x)
                    let arc = Geometry.Arc(
                        center: Geometry.Point<2>([vertex.x, vertex.y]),
                        radius: Geometry.Radius.quantized(half),
                        start: Angle.Radian.Value(_unchecked: angle),
                        end: Angle.Radian.Value(_unchecked: angle + turn)
                    )
                    if let arc {
                        trace(Geometry.Ellipse.Arc(arc), tolerance: tolerance, after: &last) { vertices.append($0) }
                    }
                    pen = next
                } else {
                    for place in corner(vertex, incoming, outgoing, outward: side, half: half, join: join, cut: stroke.cut).dropFirst() {
                        line(to: place)
                    }
                }
            }
            return vertices
        }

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
            Self.outline(vertices, isClosed: isClosed, stroke, right: half, left: half, into: &pieces)
        }

        @inlinable
        static func outline(
            _ vertices: [(x: Scalar, y: Scalar, smooth: Bool)],
            isClosed: Bool,
            _ stroke: Geometry.Path.Stroke,
            right: Scalar,
            left: Scalar,
            into pieces: inout [Self]
        ) {
            guard let first = vertices.first, let last = vertices.last else { return }
            let half = Swift.max(right, left)

            guard vertices.count > 1 else {
                switch stroke.cap {
                case .butt:
                    break

                case .round:
                    let center = Geometry.Point<2>([first.x, first.y])
                    guard let circle = Geometry.Arc.circle(center: center, radius: Geometry.Radius.quantized(half)) else { break }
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
                let outer = (x: -gap.y / length * right, y: gap.x / length * right)
                let inner = (x: -gap.y / length * left, y: gap.x / length * left)
                pieces.append(
                    Self.ring([
                        (from.x - outer.x, from.y - outer.y), (to.x - outer.x, to.y - outer.y),
                        (to.x + inner.x, to.y + inner.y), (from.x + inner.x, from.y + inner.y),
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
                guard turn != 0, (turn > 0 ? right : left) > 0 else { continue }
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
                    let corners = Self.corner(vertex, incoming, outgoing, outward: side, half: half, join: join, cut: stroke.cut)
                    let ring = turn > 0 ? corners : corners.reversed()
                    pieces.append(Self.ring([(x: vertex.x, y: vertex.y)] + ring))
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
