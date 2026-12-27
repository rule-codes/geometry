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
                    total &+= 1

                case .arc(let arc):
                    total &+= Geometry.Ellipse.Arc(arc).steps(tolerance: tolerance) ?? 0

                case .ellipticalArc(let arc):
                    total &+= arc.steps(tolerance: tolerance) ?? 0
                }
            }
            return total
        }

        @inlinable
        func polyline(tolerance: Scalar) -> [(x: Scalar, y: Scalar, smooth: Bool)] {
            var result: [(x: Scalar, y: Scalar, smooth: Bool)] = []
            result.reserveCapacity(steps(tolerance: tolerance) &+ 1)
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
        static func ring(
            from first: (x: Scalar, y: Scalar),
            through rest: some Swift.Collection<(x: Scalar, y: Scalar)>
        ) -> Self {
            let start = Geometry.Point<2>([first.x, first.y])
            var lines: [Geometry.Path.Segment] = []
            lines.reserveCapacity(rest.count)
            var previous = start
            for corner in rest {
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
        ) -> Self? {
            let middle = Geometry.Point<2>([center.x, center.y])
            let arc = Geometry.Arc(
                center: middle,
                radius: Geometry.Radius.quantized(radius),
                start: Angle.Radian.Value(_unchecked: angle),
                end: Angle.Radian.Value(_unchecked: angle + sweep)
            )
            return arc.map { arc in
                Self(
                    start: middle,
                    segments: [.line(.init(start: middle, end: arc.point(at: 0))), .arc(arc)],
                    isClosed: true
                )
            }
        }

        @inlinable
        static func direction(
            from start: (x: Scalar, y: Scalar, smooth: Bool),
            to end: (x: Scalar, y: Scalar, smooth: Bool)
        ) -> (x: Scalar, y: Scalar) {
            let gap = (x: end.x - start.x, y: end.y - start.y)
            let length = (gap.x * gap.x + gap.y * gap.y).squareRoot()
            return (gap.x / length, gap.y / length)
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
            if limit.value * ((Scalar(1) + dot) / 2).squareRoot() >= 1 {
                let reach = half / (Scalar(1) + dot)
                return [one, (vertex.x + (before.x + after.x) * reach, vertex.y + (before.y + after.y) * reach), two]
            }
            guard cut == .tangent else { return [one, two] }
            let quarter = Scalar.atan2((incoming.x * outgoing.y - incoming.y * outgoing.x).magnitude, dot) / 4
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
            var corners = ring[...]
            while corners.count > 1, let first = corners.first, let last = corners.last, last.x == first.x, last.y == first.y {
                corners = corners.dropLast()
            }
            guard let first = corners.first, let second = corners.dropFirst().first, let last = corners.last,
                shift > 0 || (shift < 0 && !ring.contains(where: { $0.smooth }))
            else { return nil }
            func turn(
                _ a: (x: Scalar, y: Scalar, smooth: Bool),
                _ b: (x: Scalar, y: Scalar, smooth: Bool),
                _ c: (x: Scalar, y: Scalar, smooth: Bool)
            ) -> Scalar {
                (b.x - a.x) * (c.y - b.y) - (b.y - a.y) * (c.x - b.x)
            }
            var (before, vertex) = (first, second)
            let isReversed = turn(last, first, vertex) < 0
            func bends(_ turn: Scalar) -> Bool { isReversed ? turn < 0 : turn > 0 }
            guard bends(turn(last, first, vertex)) else { return nil }
            for next in corners.dropFirst(2) {
                guard bends(turn(before, vertex, next)), bends(turn(first, vertex, next)) else { return nil }
                (before, vertex) = (vertex, next)
            }
            if case .round = stroke.join, shift < 0 { return nil }
            return isReversed
                ? offset(corners.reversed(), from: last, to: first, left: shift, stroke)
                : offset(corners, from: first, to: last, left: shift, stroke)
        }

        @inlinable
        static func offset(
            _ corners: some Swift.Collection<(x: Scalar, y: Scalar, smooth: Bool)>,
            from first: (x: Scalar, y: Scalar, smooth: Bool),
            to last: (x: Scalar, y: Scalar, smooth: Bool),
            left shift: Scalar,
            _ stroke: Geometry.Path.Stroke
        ) -> [(x: Scalar, y: Scalar, smooth: Bool)]? {
            let closing = direction(from: last, to: first)
            var incoming = closing
            var vertex = first
            var result: [(x: Scalar, y: Scalar, smooth: Bool)] = []
            result.reserveCapacity(shift > 0 ? corners.count : 2 &* corners.count)
            func runs(from start: (x: Scalar, y: Scalar, smooth: Bool), to end: (x: Scalar, y: Scalar, smooth: Bool), along side: (x: Scalar, y: Scalar)) -> Bool {
                (end.x - start.x) * side.x + (end.y - start.y) * side.y > 0
            }
            func move(toward next: (x: Scalar, y: Scalar, smooth: Bool)) -> Bool {
                let outgoing = direction(from: vertex, to: next)
                defer { (vertex, incoming) = (next, outgoing) }
                guard shift > 0 else {
                    let corners = corner(vertex, incoming, outgoing, outward: -1, half: -shift, join: stroke.join, cut: stroke.cut)
                    let ends = corners.count == 2 ? corners[...] : corners.dropFirst().dropLast()
                    for corner in ends { result.append((corner.x, corner.y, false)) }
                    return true
                }
                let reach = shift / (Scalar(1) + incoming.x * outgoing.x + incoming.y * outgoing.y)
                let moved = (
                    x: vertex.x - (incoming.y + outgoing.y) * reach, y: vertex.y + (incoming.x + outgoing.x) * reach, smooth: vertex.smooth
                )
                if let last = result.last, !runs(from: last, to: moved, along: incoming) { return false }
                result.append(moved)
                return true
            }
            for next in corners.dropFirst() {
                guard move(toward: next) else { return nil }
            }
            guard move(toward: first), let start = result.first, let end = result.last, shift < 0 || runs(from: end, to: start, along: closing)
            else { return nil }
            var (lowest, opening) = (start, 0)
            for index in result.indices where (result[index].x, result[index].y) < (lowest.x, lowest.y) {
                (lowest, opening) = (result[index], index)
            }
            var turned: [(x: Scalar, y: Scalar, smooth: Bool)] = []
            turned.reserveCapacity(result.count)
            for index in result.indices where index >= opening { turned.append(result[index]) }
            for index in result.indices where index < opening { turned.append(result[index]) }
            return turned
        }

        @inlinable
        static func moved(
            _ loop: [(x: Scalar, y: Scalar, smooth: Bool)],
            left shift: Scalar,
            _ stroke: Geometry.Path.Stroke,
            tolerance: Scalar
        ) -> [(x: Scalar, y: Scalar, smooth: Bool)] {
            guard let first = loop.first, let last = loop.last else { return [] }
            let half = shift.magnitude
            let side: Scalar = shift < 0 ? -1 : 1
            var incoming = direction(from: last, to: first)
            var vertices: [(x: Scalar, y: Scalar, smooth: Bool)] = []
            vertices.reserveCapacity(4 * loop.count)
            for index in loop.indices {
                let vertex = loop[index]
                let outgoing = direction(from: vertex, to: index + 1 < loop.count ? loop[index + 1] : first)
                let turn = Scalar.atan2(
                    incoming.x * outgoing.y - incoming.y * outgoing.x,
                    incoming.x * outgoing.x + incoming.y * outgoing.y
                )
                var end = (x: vertex.x - incoming.y * shift, y: vertex.y + incoming.x * shift)
                let next = (x: vertex.x - outgoing.y * shift, y: vertex.y + outgoing.x * shift)
                vertices.append((end.x, end.y, false))
                if turn != 0, (turn > 0) == (shift > 0) {
                    vertices.append((vertex.x, vertex.y, false))
                    vertices.append((next.x, next.y, false))
                } else if turn != 0 {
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
                            trace(Geometry.Ellipse.Arc(arc), tolerance: tolerance, after: &end) { vertices.append($0) }
                        }
                    } else {
                        let corners = corner(vertex, incoming, outgoing, outward: side, half: half, join: join, cut: stroke.cut)
                        for place in corners.dropFirst() { vertices.append((place.x, place.y, false)) }
                    }
                }
                incoming = outgoing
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

            let first = (x: start[0], y: start[1], smooth: false)
            var last = first
            var corners = [first]
            func gap(to next: (x: Scalar, y: Scalar, smooth: Bool)) -> Scalar {
                let gap = (x: next.x - last.x, y: next.y - last.y)
                return (gap.x * gap.x + gap.y * gap.y).squareRoot()
            }
            vertices(tolerance: tolerance) { vertex in
                let length = gap(to: vertex)
                guard length > 0, length.isFinite else { return }
                corners.append(vertex)
                last = vertex
            }
            if isClosed, corners.count > 1, !(gap(to: first) > tolerance) { corners.removeLast() }

            guard corners.count > 1, let last = corners.last else {
                switch stroke.cap {
                case .butt:
                    break

                case .round:
                    let center = Geometry.Point<2>([first.x, first.y])
                    if let circle = Geometry.Arc.circle(center: center, radius: Geometry.Radius.quantized(half)) {
                        pieces.append(Self(start: circle.point(at: 0), segments: [.arc(circle)], isClosed: true))
                    }

                case .square:
                    pieces.append(
                        Self.ring(
                            from: (first.x - half, first.y - half),
                            through: [
                                (first.x + half, first.y - half), (first.x + half, first.y + half), (first.x - half, first.y + half),
                            ]
                        )
                    )
                }
                return
            }

            func side(from start: (x: Scalar, y: Scalar, smooth: Bool), to end: (x: Scalar, y: Scalar, smooth: Bool)) {
                let direction = Self.direction(from: start, to: end)
                let across = (x: -direction.y * half, y: direction.x * half)
                pieces.append(
                    Self.ring(
                        from: (start.x - across.x, start.y - across.y),
                        through: [
                            (end.x - across.x, end.y - across.y), (end.x + across.x, end.y + across.y),
                            (start.x + across.x, start.y + across.y),
                        ]
                    )
                )
            }
            for (start, end) in zip(corners, corners.dropFirst()) { side(from: start, to: end) }
            if isClosed { side(from: last, to: first) }

            let leading = Self.direction(from: first, to: corners[1])
            var trailing = isClosed ? Self.direction(from: last, to: first) : leading
            func turn(at vertex: (x: Scalar, y: Scalar, smooth: Bool), toward next: (x: Scalar, y: Scalar, smooth: Bool)) {
                let (incoming, outgoing) = (trailing, Self.direction(from: vertex, to: next))
                trailing = outgoing
                Self.join(vertex, incoming, outgoing, stroke, half: half, into: &pieces)
            }
            for (vertex, next) in zip(corners, corners.dropFirst()) { turn(at: vertex, toward: next) }
            guard !isClosed else { return turn(at: last, toward: first) }

            switch stroke.cap {
            case .butt:
                break

            case .round:
                let start = Self.sector(
                    center: (first.x, first.y),
                    radius: half,
                    from: Scalar.atan2(leading.x, -leading.y),
                    sweep: Scalar.pi
                )
                if let start { pieces.append(start) }
                let end = Self.sector(
                    center: (last.x, last.y),
                    radius: half,
                    from: Scalar.atan2(-trailing.x, trailing.y),
                    sweep: Scalar.pi
                )
                if let end { pieces.append(end) }

            case .square:
                let back = (x: leading.x * half, y: leading.y * half)
                let forth = (x: trailing.x * half, y: trailing.y * half)
                pieces.append(
                    Self.ring(
                        from: (first.x + back.y, first.y - back.x),
                        through: [
                            (first.x - back.y, first.y + back.x),
                            (first.x - back.y - back.x, first.y + back.x - back.y),
                            (first.x + back.y - back.x, first.y - back.x - back.y),
                        ]
                    )
                )
                pieces.append(
                    Self.ring(
                        from: (last.x + forth.y, last.y - forth.x),
                        through: [
                            (last.x + forth.y + forth.x, last.y - forth.x + forth.y),
                            (last.x - forth.y + forth.x, last.y + forth.x + forth.y), (last.x - forth.y, last.y + forth.x),
                        ]
                    )
                )
            }
        }

        @inlinable
        static func join(
            _ vertex: (x: Scalar, y: Scalar, smooth: Bool),
            _ incoming: (x: Scalar, y: Scalar),
            _ outgoing: (x: Scalar, y: Scalar),
            _ stroke: Geometry.Path.Stroke,
            half: Scalar,
            into pieces: inout [Self]
        ) {
            let cross = incoming.x * outgoing.y - incoming.y * outgoing.x
            let dot = incoming.x * outgoing.x + incoming.y * outgoing.y
            let turn = Scalar.atan2(cross, dot)
            guard turn != 0 else { return }
            let side: Scalar = turn > 0 ? -1 : 1
            let join: Geometry.Path.Stroke.Join = vertex.smooth ? .round : stroke.join
            switch join {
            case .round:
                let opening = turn > 0 ? incoming : outgoing
                let sector = Self.sector(
                    center: (vertex.x, vertex.y),
                    radius: half,
                    from: Scalar.atan2(opening.x * side, -opening.y * side),
                    sweep: turn.magnitude
                )
                if let sector { pieces.append(sector) }

            case .bevel, .miter:
                let corners = Self.corner(vertex, incoming, outgoing, outward: side, half: half, join: join, cut: stroke.cut)
                pieces.append(Self.ring(from: (vertex.x, vertex.y), through: turn > 0 ? corners : corners.reversed()))
            }
        }
    }

#endif
