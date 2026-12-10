#if Affine
    public import Vector

    extension Geometry {

        @frozen public enum Polyline {}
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
            for segment in 0..<segments {
                let p0 = sample(segment - 1)
                let p1 = sample(segment)
                let p2 = sample(segment + 1)
                let p3 = sample(segment + 2)
                let dx = p2[0] - p1[0]
                let dy = p2[1] - p1[1]
                let distance = (dx * dx + dy * dy).squareRoot()
                let subdivisions = Swift.max(2, Int(distance / step))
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
            for segment in 0..<Swift.max(0, segments) {
                let start = points[segment]
                let end = points[(segment + 1) % count]
                let dx = end[0] - start[0]
                let dy = end[1] - start[1]
                let distance = (dx * dx + dy * dy).squareRoot()
                let subdivisions = Swift.max(1, Int(distance / step))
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
            var distances: [Scalar] = [0]
            distances.reserveCapacity(points.count)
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
            let total = lengths(of: points).last ?? 0
            return point(at: Swift.min(Swift.max(share.isNaN ? 0 : share, 0), 1) * total, along: points)
        }

        @inlinable
        public static func point(
            at length: Scalar,
            from first: Geometry.Point<2>,
            through rest: some Swift.Sequence<Geometry.Point<2>>
        ) -> Geometry.Point<2> {
            point(at: length, along: [first] + rest) ?? first
        }

        @inlinable
        public static func point(
            atShare share: Scalar,
            from first: Geometry.Point<2>,
            through rest: some Swift.Sequence<Geometry.Point<2>>
        ) -> Geometry.Point<2> {
            point(atShare: share, along: [first] + rest) ?? first
        }

        @inlinable
        public static func prefix(_ points: [Geometry.Point<2>], length: Scalar) -> [Geometry.Point<2>] {
            guard let first = points.first, length > 0 else { return [] }
            var kept = [first]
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
            let normals = normals(of: points)
            let lengths = lengths(of: points)
            let total = lengths.last ?? 0
            var left: [Geometry.Point<2>] = []
            var right: [Geometry.Point<2>] = []
            left.reserveCapacity(points.count)
            right.reserveCapacity(points.count)
            for index in points.indices {
                let half = halfWidth(lengths[index], total)
                let normal = normals[index]
                left.append(Geometry.Point<2>([points[index][0] + normal[0] * half, points[index][1] + normal[1] * half]))
                right.append(Geometry.Point<2>([points[index][0] - normal[0] * half, points[index][1] - normal[1] * half]))
            }
            return left + right.reversed()
        }
    }
#endif
