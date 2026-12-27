#if Affine
    public import Angle
    public import Direction
    import Point
    import Scale

    public import Numeric

    extension Geometry.Path where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public func trimmed(to share: Scale<1, Scalar>) -> Self {
            let fraction: Scalar = Swift.min(Swift.max(share.value, 0), 1)
            return Self(
                subpaths: subpaths.map { subpath in
                    let total: Scalar = subpath.length().underlying
                    return subpath.prefix(length: Geometry.ArcLength.quantized(total * fraction))
                }
            )
        }
    }

    extension Geometry.Path where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public init(_ arc: Geometry.Arc) {
            self.init(subpaths: [Subpath(start: arc.point(at: 0), segments: [.arc(arc)], isClosed: false)])
        }

        @inlinable
        public init(sector arc: Geometry.Arc) {
            let turn: Scalar = Scalar(2) * Scalar.pi
            let sweep: Scalar = Swift.min(Swift.max(arc.sweep.underlying, -turn), turn)
            var held = arc
            if let interval = Self.interval(from: arc.start, through: Angle.Radian.Value(_unchecked: sweep)) { held.interval = interval }
            self.init(subpaths: [
                Subpath(
                    start: held.center,
                    segments: [.line(.init(start: held.center, end: held.point(at: 0))), .arc(held)],
                    isClosed: true
                )
            ])
        }
    }

    extension Geometry.Path where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public func union(
            _ other: Self,
            rule: Direction::Direction.Winding.Rule,
            tolerance: Geometry.Length,
            isCancelled: () -> Bool = { false }
        ) throws(Error) -> Self {
            try combined(with: other, rule: rule, tolerance: tolerance, isCancelled: isCancelled) { $0 || $1 }
        }

        @inlinable
        public func intersection(
            _ other: Self,
            rule: Direction::Direction.Winding.Rule,
            tolerance: Geometry.Length,
            isCancelled: () -> Bool = { false }
        ) throws(Error) -> Self {
            try combined(with: other, rule: rule, tolerance: tolerance, isCancelled: isCancelled) { $0 && $1 }
        }

        @inlinable
        public func subtracting(
            _ other: Self,
            rule: Direction::Direction.Winding.Rule,
            tolerance: Geometry.Length,
            isCancelled: () -> Bool = { false }
        ) throws(Error) -> Self {
            try combined(with: other, rule: rule, tolerance: tolerance, isCancelled: isCancelled) { $0 && !$1 }
        }

        @inlinable
        public func difference(
            symmetric other: Self,
            rule: Direction::Direction.Winding.Rule,
            tolerance: Geometry.Length,
            isCancelled: () -> Bool = { false }
        ) throws(Error) -> Self {
            try combined(with: other, rule: rule, tolerance: tolerance, isCancelled: isCancelled) { $0 != $1 }
        }

        @inlinable
        public func simplified(
            rule: Direction::Direction.Winding.Rule,
            tolerance: Geometry.Length,
            isCancelled: () -> Bool = { false }
        ) throws(Error) -> Self {
            try combined(with: Self(subpaths: []), rule: rule, tolerance: tolerance, isCancelled: isCancelled) { one, _ in one }
        }

        @inlinable
        public func inset(
            by distance: Geometry.Length,
            join: Stroke.Join,
            cut: Stroke.Cut = .bevel,
            rule: Direction::Direction.Winding.Rule,
            tolerance: Geometry.Length,
            isCancelled: () -> Bool = { false }
        ) throws(Error) -> Self {
            let allowance = tolerance.underlying
            guard allowance.isFinite, allowance > 0 else { throw .tolerance }
            let half = distance.underlying.magnitude
            let stroke = Stroke(width: .quantized(half * Scalar(2)), join: join, cap: .butt, cut: cut)
            try stroke.check()

            let share = allowance / 2
            let rings = try rings(tolerance: share)
            if isCancelled() { throw .cancelled }
            if rings.count == 1, let moved = Subpath.convex(rings[0], left: distance.underlying, stroke) {
                guard Self.isFinite(moved) else { throw .coordinate }
                return Self(loops: [moved])
            }
            let region = try Self.loops(rings, [], rule: rule, isCancelled: isCancelled) { one, _ in one }
            guard half > 0 else { return Self(loops: region) }
            var moved: [[(x: Scalar, y: Scalar, smooth: Bool)]] = []
            moved.reserveCapacity(region.count)
            for loop in region {
                let ring = Subpath.moved(Self.eased(loop), left: distance.underlying, stroke, tolerance: share)
                guard Self.isFinite(ring) else { throw .coordinate }
                moved.append(ring)
            }
            return Self(loops: try Self.loops(moved, [], isCancelled: isCancelled) { turns in turns.x > 0 })
        }
    }

    extension Geometry.Path where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        func combined(
            with other: Self,
            rule: Direction::Direction.Winding.Rule,
            tolerance: Geometry.Length,
            isCancelled: () -> Bool,
            keeping: (Bool, Bool) -> Bool
        ) throws(Error) -> Self {
            let allowance = tolerance.underlying
            guard allowance.isFinite, allowance > 0 else { throw .tolerance }
            let rings = (try rings(tolerance: allowance), try other.rings(tolerance: allowance))
            return Self(loops: try Self.loops(rings.0, rings.1, rule: rule, isCancelled: isCancelled, keeping: keeping))
        }

        @inlinable
        func rings(tolerance: Scalar) throws(Error) -> [[(x: Scalar, y: Scalar, smooth: Bool)]] {
            var rings: [[(x: Scalar, y: Scalar, smooth: Bool)]] = []
            rings.reserveCapacity(subpaths.count)
            for subpath in subpaths {
                let ring = subpath.polyline(tolerance: tolerance)
                guard Self.isFinite(ring) else { throw .coordinate }
                rings.append(ring)
            }
            return rings
        }

        @inlinable
        static func isFinite(_ ring: [(x: Scalar, y: Scalar, smooth: Bool)]) -> Bool {
            ring.allSatisfy { $0.x.isFinite && $0.y.isFinite }
        }

        @inlinable
        static func loops(
            _ one: [[(x: Scalar, y: Scalar, smooth: Bool)]],
            _ two: [[(x: Scalar, y: Scalar, smooth: Bool)]],
            rule: Direction::Direction.Winding.Rule,
            isCancelled: () -> Bool,
            keeping: (Bool, Bool) -> Bool
        ) throws(Error) -> [[(x: Scalar, y: Scalar, smooth: Bool)]] {
            try loops(one, two, isCancelled: isCancelled) { turns in
                keeping(
                    rule.contains(Direction::Direction.Winding.Number(exactly: turns.x)),
                    rule.contains(Direction::Direction.Winding.Number(exactly: turns.y))
                )
            }
        }

        @inlinable
        static func loops(
            _ one: [[(x: Scalar, y: Scalar, smooth: Bool)]],
            _ two: [[(x: Scalar, y: Scalar, smooth: Bool)]],
            isCancelled: () -> Bool,
            where filled: (SIMD2<Int>) -> Bool
        ) throws(Error) -> [[(x: Scalar, y: Scalar, smooth: Bool)]] {
            func check() throws(Error) { if isCancelled() { throw .cancelled } }
            try check()
            guard let grid = Grid(one + two) else { return [] }
            var arrangement = Arrangement()
            arrangement.reserve(one.reduce(0) { $0 &+ $1.count } &+ two.reduce(0) { $0 &+ $1.count })
            for ring in one {
                for point in ring { arrangement.add(grid.corner(point)) }
                arrangement.close(layer: 0)
            }
            for ring in two {
                for point in ring { arrangement.add(grid.corner(point)) }
                arrangement.close(layer: 1)
            }
            let loops = try arrangement.loops(where: filled, check: check)
            return loops.map { $0.map(grid.point) }
        }

        @inlinable
        static func eased(_ loop: [(x: Scalar, y: Scalar, smooth: Bool)]) -> [(x: Scalar, y: Scalar, smooth: Bool)] {
            guard loop.count > 1, var before = loop.last else { return loop }
            var earlier = loop[loop.count - 2]
            var (corner, after) = (loop[0], loop[1])
            var result: [(x: Scalar, y: Scalar, smooth: Bool)] = []
            result.reserveCapacity(loop.count)
            func turn(
                _ before: (x: Scalar, y: Scalar, smooth: Bool),
                _ corner: (x: Scalar, y: Scalar, smooth: Bool),
                _ after: (x: Scalar, y: Scalar, smooth: Bool)
            ) -> Scalar {
                let (one, two) = ((x: corner.x - before.x, y: corner.y - before.y), (x: after.x - corner.x, y: after.y - corner.y))
                return Scalar.atan2(one.x * two.y - one.y * two.x, one.x * two.x + one.y * two.y).magnitude
            }
            func ease(before later: (x: Scalar, y: Scalar, smooth: Bool)) {
                var smooth = corner.smooth
                if !smooth, before.smooth || after.smooth {
                    let own = turn(before, corner, after)
                    smooth =
                        before.smooth && own <= Scalar(2) * turn(earlier, before, corner)
                        || after.smooth && own <= Scalar(2) * turn(corner, after, later)
                }
                result.append((corner.x, corner.y, smooth))
                (earlier, before, corner, after) = (before, corner, after, later)
            }
            for later in loop.dropFirst(2) { ease(before: later) }
            ease(before: loop[0])
            ease(before: loop[1])
            return result
        }

        @inlinable
        init(loops: [[(x: Scalar, y: Scalar, smooth: Bool)]]) {
            self.init(
                subpaths: loops.compactMap { loop in
                    loop.first.map { first in Subpath.ring(from: (first.x, first.y), through: loop.dropFirst().lazy.map { ($0.x, $0.y) }) }
                }
            )
        }
    }
#endif
