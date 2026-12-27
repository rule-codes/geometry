#if Affine
    import Cardinal
    import Point

    public import Numeric

    extension Geometry.Path {

        @usableFromInline
        struct Winding {

            @usableFromInline let target: (x: Scalar, y: Scalar)
            @usableFromInline var current: (x: Scalar, y: Scalar)
            @usableFromInline var turns = 0

            @inlinable
            init(around target: (x: Scalar, y: Scalar)) {
                self.target = target
                self.current = target
            }
        }
    }

    extension Geometry.Path.Winding {

        @inlinable
        mutating func edge(to next: (x: Scalar, y: Scalar)) {
            let side = (next.x - current.x) * (target.y - current.y) - (target.x - current.x) * (next.y - current.y)
            if current.y <= target.y {
                if next.y > target.y, side > 0 { turns += 1 }
            } else if next.y <= target.y, side < 0 {
                turns -= 1
            }
            current = next
        }

        @inlinable
        func isClear(of points: [(x: Scalar, y: Scalar)]) -> Bool {
            var (low, high) = (current, current)
            for point in points {
                low = (min(low.x, point.x), min(low.y, point.y))
                high = (max(high.x, point.x), max(high.y, point.y))
            }
            if low.x == high.x, low.y == high.y { return true }
            return !(low.x <= target.x && target.x <= high.x && low.y <= target.y && target.y <= high.y)
        }
    }

    extension Geometry.Path.Winding where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        mutating func walk(_ points: [(x: Scalar, y: Scalar)], depth: Int) {
            guard depth > 0, !isClear(of: points) else {
                if let last = points.last { edge(to: last) }
                return
            }
            let halves = Geometry.Bezier.halves(points)
            walk(halves.left, depth: depth - 1)
            walk(halves.right, depth: depth - 1)
        }

        @inlinable
        mutating func add(_ subpath: Geometry.Path.Subpath) {
            let first = (x: subpath.start[0], y: subpath.start[1])
            current = first
            for segment in subpath.segments {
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
                    add(Geometry.Ellipse.Arc(arc))

                case .ellipticalArc(let arc):
                    add(arc)
                }
            }
            edge(to: first)
        }

        @inlinable
        mutating func add(_ arc: Geometry.Ellipse.Arc) {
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
                guard depth > 0, !isClear(of: [corner, end]) else {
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
    }
#endif
