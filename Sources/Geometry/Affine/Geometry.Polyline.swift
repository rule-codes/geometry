#if Affine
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
            let c0: Scalar = 2 * b
            let c1: Scalar = (-a + c) * t
            let c2: Scalar = (2 * a - 5 * b + 4 * c - d) * t2
            let c3: Scalar = (-a + 3 * b - 3 * c + d) * t3
            return (c0 + c1 + c2 + c3) / 2
        }

        @inlinable
        // swift-linter:disable:next compound identifier
        // REASON: the spline is named for Edwin Catmull and Raphael Rom (1974); `catmullRom` is that name.
        public static func catmullRom(
            _ points: [Geometry.Point<2>],
            closure: Closure,
            step: Scalar = 2.5
        ) -> [Geometry.Point<2>] {
            guard points.count >= 2 else { return points }
            var output: [Geometry.Point<2>] = []
            let count = points.count
            let last = points.index(before: points.endIndex)
            let segments = closure == .closed ? count : last
            func sample(_ index: Int) -> Geometry.Point<2> {
                if closure == .closed {
                    return points[((index % count) + count) % count]
                }
                return points[Swift.min(Swift.max(index, 0), last)]
            }
            func subdivisions(_ segment: Int) -> Int {
                let p1 = sample(segment)
                let p2 = sample(segment + 1)
                let dx = p2[0] - p1[0]
                let dy = p2[1] - p1[1]
                return Swift.max(2, Int((dx * dx + dy * dy).squareRoot() / step))
            }
            var total = closure == .open ? 1 : 0
            for segment in 0..<segments { total += subdivisions(segment) }
            output.reserveCapacity(total)
            for segment in 0..<segments {
                let p0 = sample(segment - 1)
                let p1 = sample(segment)
                let p2 = sample(segment + 1)
                let p3 = sample(segment + 2)
                let subdivisions = subdivisions(segment)
                for part in 0..<subdivisions {
                    let t = Scalar(part) / Scalar(subdivisions)
                    let t2 = t * t
                    let t3 = t2 * t
                    let x = catmullRomAxis(p0[0], p1[0], p2[0], p3[0], t: t, t2: t2, t3: t3)
                    let y = catmullRomAxis(p0[1], p1[1], p2[1], p3[1], t: t, t2: t2, t3: t3)
                    output.append(Geometry.Point<2>([x, y]))
                }
            }
            if closure == .open, let last = points.last {
                output.append(last)
            }
            return output
        }

        @inlinable
        public static func subdivided(
            _ points: [Geometry.Point<2>],
            closure: Closure,
            step: Scalar
        ) -> [Geometry.Point<2>] {
            guard !points.isEmpty else { return [] }
            var output: [Geometry.Point<2>] = []
            let count = points.count
            let last = points.index(before: points.endIndex)
            let segments = closure == .closed ? count : last
            func subdivisions(_ segment: Int) -> Int {
                let start = points[segment]
                let end = points[(segment + 1) % count]
                let dx = end[0] - start[0]
                let dy = end[1] - start[1]
                return Swift.max(1, Int((dx * dx + dy * dy).squareRoot() / step))
            }
            var total = closure == .open ? 1 : 0
            for segment in 0..<Swift.max(0, segments) { total += subdivisions(segment) }
            output.reserveCapacity(total)
            for segment in 0..<Swift.max(0, segments) {
                let start = points[segment]
                let end = points[(segment + 1) % count]
                let dx = end[0] - start[0]
                let dy = end[1] - start[1]
                let subdivisions = subdivisions(segment)
                for part in 0..<subdivisions {
                    let fraction = Scalar(part) / Scalar(subdivisions)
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
            guard !points.isEmpty else { return [] }
            let last = points.endIndex - 1
            return points.indices.map { index in
                let next = points[Swift.min(index + 1, last)]
                let previous = points[Swift.max(index - 1, 0)]
                return normal(of: Vector<2, Scalar>(x: next[0] - previous[0], y: next[1] - previous[1]))
            }
        }

        @inlinable
        public static func lengths(of points: [Geometry.Point<2>]) -> [Scalar] {
            guard !points.isEmpty else { return [] }
            var distances: [Scalar] = []
            distances.reserveCapacity(points.count)
            distances.append(0)
            for index in points.indices.dropFirst() {
                let dx = points[index][0] - points[index - 1][0]
                let dy = points[index][1] - points[index - 1][1]
                distances.append(distances[index - 1] + (dx * dx + dy * dy).squareRoot())
            }
            return distances
        }
    }

    extension Geometry.Polyline where Scalar: BinaryFloatingPoint {

        @inlinable
        public static func point(at length: Scalar, along points: [Geometry.Point<2>]) -> Geometry.Point<2>? {
            guard let first = points.first else { return nil }
            guard length > 0 else { return first }
            var walked: Scalar = 0
            for index in points.indices.dropFirst() {
                let dx = points[index][0] - points[index - 1][0]
                let dy = points[index][1] - points[index - 1][1]
                let piece = (dx * dx + dy * dy).squareRoot()
                if piece > 0, walked + piece >= length {
                    let share = (length - walked) / piece
                    return Geometry.Point<2>([points[index - 1][0] + dx * share, points[index - 1][1] + dy * share])
                }
                walked += piece
            }
            return points.last
        }

        @inlinable
        public static func point(atShare share: Scalar, along points: [Geometry.Point<2>]) -> Geometry.Point<2>? {
            var total: Scalar = 0
            for index in points.indices.dropFirst() {
                let dx = points[index][0] - points[index - 1][0]
                let dy = points[index][1] - points[index - 1][1]
                total += (dx * dx + dy * dy).squareRoot()
            }
            return point(at: Swift.min(Swift.max(share.isNaN ? 0 : share, 0), 1) * total, along: points)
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
                let dx = next[0] - previous[0]
                let dy = next[1] - previous[1]
                let piece = (dx * dx + dy * dy).squareRoot()
                if piece > 0, walked + piece >= length {
                    let share = (length - walked) / piece
                    return Geometry.Point<2>([previous[0] + dx * share, previous[1] + dy * share])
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
            var points: [Geometry.Point<2>] = []
            points.reserveCapacity(1 + rest.underestimatedCount)
            points.append(first)
            points.append(contentsOf: rest)
            return point(atShare: share, along: points) ?? first
        }

        @inlinable
        public static func prefix(_ points: [Geometry.Point<2>], length: Scalar) -> [Geometry.Point<2>] {
            guard let first = points.first, length > 0 else { return [] }
            var kept: [Geometry.Point<2>] = []
            kept.reserveCapacity(points.count)
            kept.append(first)
            var walked: Scalar = 0
            for index in points.indices.dropFirst() {
                let dx = points[index][0] - points[index - 1][0]
                let dy = points[index][1] - points[index - 1][1]
                let piece = (dx * dx + dy * dy).squareRoot()
                if walked + piece >= length {
                    let share = piece > 0 ? (length - walked) / piece : 0
                    kept.append(Geometry.Point<2>([points[index - 1][0] + dx * share, points[index - 1][1] + dy * share]))
                    return kept
                }
                kept.append(points[index])
                walked += piece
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
            let last = points.endIndex - 1
            var total: Scalar = 0
            for index in points.indices.dropFirst() {
                let dx = points[index][0] - points[index - 1][0]
                let dy = points[index][1] - points[index - 1][1]
                total += (dx * dx + dy * dy).squareRoot()
            }
            var ribbon = [Geometry.Point<2>](repeating: points[0], count: 2 * count)
            var along: Scalar = 0
            for index in points.indices {
                if index > 0 {
                    let dx = points[index][0] - points[index - 1][0]
                    let dy = points[index][1] - points[index - 1][1]
                    along += (dx * dx + dy * dy).squareRoot()
                }
                let next = points[Swift.min(index + 1, last)]
                let previous = points[Swift.max(index - 1, 0)]
                let normal = normal(of: Vector<2, Scalar>(x: next[0] - previous[0], y: next[1] - previous[1]))
                let half = halfWidth(along, total)
                let point = points[index]
                ribbon[index] = Geometry.Point<2>([point[0] + normal[0] * half, point[1] + normal[1] * half])
                ribbon[2 * count - 1 - index] = Geometry.Point<2>([point[0] - normal[0] * half, point[1] - normal[1] * half])
            }
            return ribbon
        }
    }
#endif
