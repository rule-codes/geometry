#if Affine
    public import Scale
    public import Vector

    extension Geometry {

        public enum Polyline {}
    }

    extension Geometry.Polyline where Scalar: BinaryFloatingPoint {

        @inlinable
        static func catmullRomAxis(
            _ a: Scalar,
            _ b: Scalar,
            _ c: Scalar,
            _ d: Scalar,
            t: Scalar,
            t2: Scalar,
            t3: Scalar
        ) -> Scalar {
            let c0: Scalar = Scalar(2) * b
            let c1: Scalar = (-a + c) * t
            let c2: Scalar = (Scalar(2) * a - Scalar(5) * b + Scalar(4) * c - d) * t2
            let c3: Scalar = (-a + Scalar(3) * b - Scalar(3) * c + d) * t3
            return (c0 + c1 + c2 + c3) / 2
        }

        @inlinable
        static func pieces(from start: Geometry.Point<2>, to end: Geometry.Point<2>, step: Scalar, least: Int) -> Int {
            let wanted = start.distance(to: end).underlying / step
            guard wanted > Scalar(least) else { return least }
            guard wanted < 65536, let pieces = Int(exactly: wanted.rounded(.down)) else { return 65536 }
            return pieces
        }

        @inlinable
        static func spans(
            from first: Geometry.Point<2>,
            through second: Geometry.Point<2>,
            _ rest: ArraySlice<Geometry.Point<2>>,
            to last: Geometry.Point<2>,
            closure: Closure,
            _ body: (_ before: Geometry.Point<2>, _ start: Geometry.Point<2>, _ end: Geometry.Point<2>, _ after: Geometry.Point<2>) -> Void
        ) {
            var before = closure == .closed ? last : first
            var start = first
            var end = second
            for after in rest {
                body(before, start, end, after)
                (before, start, end) = (start, end, after)
            }
            switch closure {
            case .open:
                body(before, start, end, last)

            case .closed:
                body(before, start, end, first)
                body(start, end, first, second)
            }
        }

        @inlinable
        public static func spline(
            _ points: [Geometry.Point<2>],
            closure: Closure,
            step: Scalar = 2.5
        ) -> [Geometry.Point<2>] {
            let following = points.dropFirst()
            guard let first = points.first, let second = following.first, let last = points.last else { return points }
            let rest = following.dropFirst()
            var output: [Geometry.Point<2>] = []
            var total = 1
            spans(from: first, through: second, rest, to: last, closure: closure) { _, start, end, _ in
                total &+= pieces(from: start, to: end, step: step, least: 2)
            }
            output.reserveCapacity(total)
            spans(from: first, through: second, rest, to: last, closure: closure) { p0, p1, p2, p3 in
                let pieces = pieces(from: p1, to: p2, step: step, least: 2)
                for part in stride(from: 0, to: pieces, by: 1) {
                    let t = Scalar(part) / Scalar(pieces)
                    let t2 = t * t
                    let t3 = t2 * t
                    let x = catmullRomAxis(p0[0], p1[0], p2[0], p3[0], t: t, t2: t2, t3: t3)
                    let y = catmullRomAxis(p0[1], p1[1], p2[1], p3[1], t: t, t2: t2, t3: t3)
                    output.append(Geometry.Point<2>([x, y]))
                }
            }
            if closure == .open { output.append(last) }
            return output
        }

        @inlinable
        static func sides(
            of points: [Geometry.Point<2>],
            closure: Closure,
            _ body: (_ start: Geometry.Point<2>, _ end: Geometry.Point<2>) -> Void
        ) {
            guard let first = points.first else { return }
            var start = first
            for end in points.dropFirst() {
                body(start, end)
                start = end
            }
            if closure == .closed { body(start, first) }
        }

        @inlinable
        public static func subdivided(
            _ points: [Geometry.Point<2>],
            closure: Closure,
            step: Scalar
        ) -> [Geometry.Point<2>] {
            var output: [Geometry.Point<2>] = []
            var total = 1
            sides(of: points, closure: closure) { start, end in
                total &+= pieces(from: start, to: end, step: step, least: 1)
            }
            output.reserveCapacity(total)
            sides(of: points, closure: closure) { start, end in
                let dx = end[0] - start[0]
                let dy = end[1] - start[1]
                let pieces = pieces(from: start, to: end, step: step, least: 1)
                for part in stride(from: 0, to: pieces, by: 1) {
                    let fraction = Scalar(part) / Scalar(pieces)
                    output.append(Geometry.Point<2>([start[0] + dx * fraction, start[1] + dy * fraction]))
                }
            }
            if closure == .open, let last = points.last {
                output.append(last)
            }
            return output
        }

        @inlinable
        public static func normal(of vector: Vector<2, Scalar>) -> Vector<2, Scalar> {
            let length = vector.length
            guard length > 1e-9 else { return .zero }
            return Vector<2, Scalar>(x: -vector.y / length, y: vector.x / length)
        }

        @inlinable
        public static func unit(of vector: Vector<2, Scalar>) -> Vector<2, Scalar> {
            let length = vector.length
            guard length > 1e-9 else { return .zero }
            return vector.scaled(by: 1 / length)
        }

        @inlinable
        public static func normals(of points: [Geometry.Point<2>]) -> [Vector<2, Scalar>] {
            guard let first = points.first else { return [] }
            var normals: [Vector<2, Scalar>] = []
            normals.reserveCapacity(points.count)
            var (previous, current) = (first, first)
            for next in points.dropFirst() {
                normals.append(normal(of: Vector<2, Scalar>(x: next[0] - previous[0], y: next[1] - previous[1])))
                (previous, current) = (current, next)
            }
            normals.append(normal(of: Vector<2, Scalar>(x: current[0] - previous[0], y: current[1] - previous[1])))
            return normals
        }

        @inlinable
        public static func lengths(of points: [Geometry.Point<2>]) -> [Scalar] {
            guard var previous = points.first else { return [] }
            var distances: [Scalar] = []
            distances.reserveCapacity(points.count)
            var walked: Scalar = 0
            distances.append(walked)
            for next in points.dropFirst() {
                walked += previous.distance(to: next).underlying
                distances.append(walked)
                previous = next
            }
            return distances
        }

        @inlinable
        static func length(from first: Geometry.Point<2>, through rest: some Swift.Sequence<Geometry.Point<2>>) -> Scalar {
            var previous = first
            var total: Scalar = 0
            for next in rest {
                total += previous.distance(to: next).underlying
                previous = next
            }
            return total
        }
    }

    extension Geometry.Polyline where Scalar: BinaryFloatingPoint {

        @inlinable
        public static func point(at length: Scalar, along points: [Geometry.Point<2>]) -> Geometry.Point<2>? {
            guard let first = points.first else { return nil }
            return point(at: length, from: first, through: points.dropFirst())
        }

        @inlinable
        public static func point(atShare share: Scalar, along points: [Geometry.Point<2>]) -> Geometry.Point<2>? {
            guard let first = points.first else { return nil }
            return point(atShare: share, from: first, along: points.dropFirst())
        }

        @inlinable
        static func point(
            atShare share: Scalar,
            from first: Geometry.Point<2>,
            along rest: some Swift.Collection<Geometry.Point<2>>
        ) -> Geometry.Point<2> {
            let share = Swift.min(Swift.max(share.isNaN ? 0 : share, 0), 1)
            return point(at: share * length(from: first, through: rest), from: first, through: rest)
        }

        @inlinable
        public static func point(
            at length: Scalar,
            from first: Geometry.Point<2>,
            through rest: some Swift.Sequence<Geometry.Point<2>>
        ) -> Geometry.Point<2> {
            guard length > 0 else { return first }
            var previous = first
            var walked: Scalar = 0
            for next in rest {
                let piece = previous.distance(to: next).underlying
                if walked + piece >= length {
                    return previous.lerp(to: next, t: Scale((length - walked) / piece))
                }
                walked += piece
                previous = next
            }
            return previous
        }

        @inlinable
        public static func point(
            atShare share: Scalar,
            from first: Geometry.Point<2>,
            through rest: some Swift.Sequence<Geometry.Point<2>>
        ) -> Geometry.Point<2> {
            point(atShare: share, from: first, along: Array(rest))
        }

        @inlinable
        public static func prefix(_ points: [Geometry.Point<2>], length: Scalar) -> [Geometry.Point<2>] {
            guard var previous = points.first, length > 0 else { return [] }
            var kept: [Geometry.Point<2>] = []
            kept.reserveCapacity(points.count)
            kept.append(previous)
            var walked: Scalar = 0
            for next in points.dropFirst() {
                let piece = previous.distance(to: next).underlying
                if walked + piece >= length {
                    kept.append(previous.lerp(to: next, t: Scale((length - walked) / piece)))
                    return kept
                }
                kept.append(next)
                walked += piece
                previous = next
            }
            return kept
        }
    }

    extension Geometry.Polyline where Scalar: BinaryFloatingPoint {

        @inlinable
        public static func ribbon(
            _ points: [Geometry.Point<2>],
            halfWidth: (_ along: Scalar, _ total: Scalar) -> Scalar
        ) -> [Geometry.Point<2>] {
            guard points.count >= 2 else { return [] }
            let count = points.count
            let total = length(from: points[0], through: points.dropFirst())
            var ribbon = [Geometry.Point<2>](repeating: points[0], count: 2 * count)
            var along: Scalar = 0
            var previous = points[0]
            for index in points.indices {
                let point = points[index]
                if index > 0 { along += previous.distance(to: point).underlying }
                let next = index + 1 < points.count ? points[index + 1] : point
                let normal = normal(of: Vector<2, Scalar>(x: next[0] - previous[0], y: next[1] - previous[1]))
                let half = halfWidth(along, total)
                ribbon[index] = Geometry.Point<2>([point[0] + normal[0] * half, point[1] + normal[1] * half])
                ribbon[2 * count - 1 - index] = Geometry.Point<2>([point[0] - normal[0] * half, point[1] - normal[1] * half])
                previous = point
            }
            return ribbon
        }
    }
#endif
