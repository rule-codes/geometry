#if Affine
    import Direction
    @testable import Geometry
    import Numeric
    import Scale
    import Testing

    private typealias Geo = Geometry<Double, Void>
    private typealias Narrow = Geometry<Float, Void>

    private struct Seeded: RandomNumberGenerator {
        var state: UInt64

        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var mixed = state
            mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
            mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
            return mixed ^ (mixed >> 31)
        }
    }

    private let fine = Geo.Length.quantized(1e-3)

    private func path(_ rings: [(Double, Double)]...) -> Geo.Path {
        .init(subpaths: rings.compactMap { ring in Geo.Path.polygon(vertices: ring.map { .init([$0.0, $0.1]) })?.subpaths[0] })
    }

    private func box(_ left: Double, _ bottom: Double, _ right: Double, _ top: Double) -> [(Double, Double)] {
        [(left, bottom), (right, bottom), (right, top), (left, top)]
    }

    private func corners<Scalar>(_ subpath: Geometry<Scalar, Void>.Path.Subpath) -> [(x: Double, y: Double)]
    where Scalar: BinaryFloatingPoint & Numeric.Transcendental {
        ([subpath.start] + subpath.segments.compactMap(\.end)).map { (Double($0[0]), Double($0[1])) }
    }

    private func areas(_ path: Geo.Path) -> [Double] {
        path.subpaths.map { subpath in
            let points = corners(subpath)
            let origin = points[0]
            var sum = 0.0
            for index in points.indices {
                let (a, b) = (points[index], points[(index + 1) % points.count])
                sum += (a.x - origin.x) * (b.y - origin.y) - (b.x - origin.x) * (a.y - origin.y)
            }
            return sum / 2
        }
    }

    private func area(_ path: Geo.Path) -> Double { areas(path).reduce(0, +) }

    private func close(_ one: Double, _ two: Double, within: Double = 1e-8) -> Bool { abs(one - two) <= within }

    private func scribble(_ count: Int, using source: inout Seeded) -> Geo.Path {
        path((0..<count).map { _ in (Double.random(in: 0...10, using: &source), Double.random(in: 0...10, using: &source)) })
    }

    @Suite
    struct `Geometry.Path where Scalar is BinaryFloatingPoint & Numeric.Transcendental Tests` {

        @Test(arguments: 0..<60 as Range<UInt64>, [Direction.Winding.Rule.nonzero, .evenodd])
        func `The areas of random regions obey the laws of sets`(seed: UInt64, rule: Direction.Winding.Rule) throws {
            var source = Seeded(state: seed)
            let one = scribble(3 + Int(seed % 9), using: &source)
            let two = scribble(3 + Int(seed % 7), using: &source)
            let union = try one.union(two, rule: rule, tolerance: fine)
            let intersection = try one.intersection(two, rule: rule, tolerance: fine)
            let less = try one.subtracting(two, rule: rule, tolerance: fine)
            let difference = try one.difference(symmetric: two, rule: rule, tolerance: fine)
            let first = area(try one.simplified(rule: rule, tolerance: fine))
            let second = area(try two.simplified(rule: rule, tolerance: fine))
            #expect(first > 0 && second > 0)
            #expect(close(area(union) + area(intersection), first + second))
            #expect(close(area(less), first - area(intersection)))
            #expect(close(area(difference), area(union) - area(intersection)))

            for _ in 0..<60 {
                let point = Geo.Point<2>([.random(in: -1...11, using: &source), .random(in: -1...11, using: &source)])
                let (a, b) = (one.contains(point, rule: rule), two.contains(point, rule: rule))
                for reading in Direction.Winding.Rule.allCases {
                    #expect(union.contains(point, rule: reading) == (a || b))
                    #expect(intersection.contains(point, rule: reading) == (a && b))
                    #expect(less.contains(point, rule: reading) == (a && !b))
                    #expect(difference.contains(point, rule: reading) == (a != b))
                }
            }
        }

        @Test(arguments: 0..<30 as Range<UInt64>)
        func `Loops meet at corners only, turn at each, and start at the lowest`(seed: UInt64) throws {
            var source = Seeded(state: seed)
            func points(_ count: Int) -> [Narrow.Point<2>] {
                (0..<count).map { _ in .init([.random(in: 0...1, using: &source), .random(in: 0...1, using: &source)]) }
            }
            let one = try #require(Narrow.Path.polygon(vertices: points(14)))
            let two = try #require(Narrow.Path.polygon(vertices: points(14)))
            let result = try one.difference(symmetric: two, rule: .evenodd, tolerance: .quantized(1e-3))
            let loops = result.subpaths.map { corners($0) }
            func side(_ a: (x: Double, y: Double), _ b: (x: Double, y: Double), _ c: (x: Double, y: Double)) -> Double {
                let turn = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
                return turn > 0 ? 1 : turn < 0 ? -1 : 0
            }
            var edges: [(a: (x: Double, y: Double), b: (x: Double, y: Double))] = []
            for loop in loops {
                #expect(loop.dropFirst().allSatisfy { ($0.x, $0.y) > (loop[0].x, loop[0].y) })
                for index in loop.indices {
                    let (a, b, c) = (loop[index], loop[(index + 1) % loop.count], loop[(index + 2) % loop.count])
                    #expect(side(a, b, c) != 0)
                    edges.append((a, b))
                }
            }
            #expect(edges.count > 20)
            var crossings = 0
            for first in edges.indices {
                for second in edges.indices.dropFirst(first + 1) {
                    let (p, q) = (edges[first], edges[second])
                    if side(p.a, p.b, q.a) * side(p.a, p.b, q.b) < 0, side(q.a, q.b, p.a) * side(q.a, q.b, p.b) < 0 { crossings += 1 }
                }
            }
            #expect(crossings == 0)
        }

        @Test
        func `Regions that share an edge join into one loop and have no intersection`() throws {
            let (left, right) = (path(box(0, 0, 2, 2)), path(box(2, 0, 5, 2)))
            #expect(try left.union(right, rule: .nonzero, tolerance: fine) == path(box(0, 0, 5, 2)))
            #expect(try left.intersection(right, rule: .nonzero, tolerance: fine) == Geo.Path(subpaths: []))
            #expect(try left.subtracting(right, rule: .nonzero, tolerance: fine) == left)
        }

        @Test(arguments: [0.1, 0.7, 1.3, 2.9])
        func `Turned regions that share an edge, computed apart, leave no sliver`(angle: Double) throws {
            func turned(_ ring: [(Double, Double)], shift: Double) -> Geo.Path {
                path(
                    ring.map { x, y in
                        let along = x + shift
                        return (along * Double.cos(angle) - y * Double.sin(angle), along * Double.sin(angle) + y * Double.cos(angle))
                    }
                )
            }
            let one = turned(box(0, 0, 0.3, 1), shift: 0)
            let two = turned(box(0, 0, 0.6, 1), shift: 0.1 + 0.2)
            let union = try one.union(two, rule: .nonzero, tolerance: fine)
            #expect(union.subpaths.count == 1)
            #expect(close(area(union), 0.9))
            #expect(try one.intersection(two, rule: .nonzero, tolerance: fine) == Geo.Path(subpaths: []))
        }

        @Test
        func `Regions that share a corner stay two loops`() throws {
            let (one, two) = (path(box(0, 0, 1, 1)), path(box(1, 1, 2, 2)))
            #expect(try one.union(two, rule: .nonzero, tolerance: fine) == path(box(0, 0, 1, 1), box(1, 1, 2, 2)))
            #expect(try one.intersection(two, rule: .nonzero, tolerance: fine) == Geo.Path(subpaths: []))
        }

        @Test
        func `A region and itself, run either way, are one region`() throws {
            let one = path([(0, 0), (4, 1), (3, 5), (1, 3)])
            let back = path([(1, 3), (3, 5), (4, 1), (0, 0)])
            #expect(try one.union(back, rule: .nonzero, tolerance: fine) == one)
            #expect(try one.intersection(back, rule: .evenodd, tolerance: fine) == one)
            #expect(try one.subtracting(back, rule: .nonzero, tolerance: fine).isEmpty)
            #expect(try one.difference(symmetric: back, rule: .nonzero, tolerance: fine).isEmpty)
        }

        @Test
        func `A region inside another is absorbed, or cut out as a clockwise hole`() throws {
            let (outer, inner) = (path(box(0, 0, 6, 6)), path(box(2, 2, 4, 4)))
            #expect(try outer.union(inner, rule: .nonzero, tolerance: fine) == outer)
            #expect(try outer.intersection(inner, rule: .nonzero, tolerance: fine) == inner)
            #expect(try inner.subtracting(outer, rule: .nonzero, tolerance: fine).isEmpty)
            let ring = try outer.subtracting(inner, rule: .nonzero, tolerance: fine)
            #expect(ring == path(box(0, 0, 6, 6), [(2, 2), (2, 4), (4, 4), (4, 2)]))
            #expect(areas(ring) == [36, -4])
            let island = try ring.union(path(box(2.5, 2.5, 3.5, 3.5)), rule: .nonzero, tolerance: fine)
            #expect(areas(island) == [36, -4, 1])
        }

        @Test
        func `A hole that touches the outline or another hole stays a loop of its own`() throws {
            let plate = path(box(0, 0, 6, 6))
            let holes = path([(0, 3), (1, 2), (2, 3), (1, 4)], [(2, 3), (3, 2), (4, 3), (3, 4)])
            let result = try plate.subtracting(holes, rule: .nonzero, tolerance: fine)
            #expect(areas(result) == [36, -2, -2])
        }

        @Test
        func `Regions apart have an empty intersection, and nothing with nothing is empty`() throws {
            let (one, two) = (path(box(0, 0, 1, 1)), path(box(3, 3, 4, 4)))
            let none = Geo.Path(subpaths: [])
            #expect(try one.intersection(two, rule: .nonzero, tolerance: fine) == none)
            #expect(try areas(one.union(two, rule: .nonzero, tolerance: fine)) == [1, 1])
            #expect(try none.union(none, rule: .nonzero, tolerance: fine).isEmpty)
            #expect(try one.union(none, rule: .nonzero, tolerance: fine) == one)
            #expect(try path([(0, 0), (2, 0), (1, 0)]).simplified(rule: .nonzero, tolerance: fine).isEmpty)
        }

        @Test
        func `A region that crosses itself is outlined under the stated rule`() throws {
            let bow = path([(0, 0), (2, 2), (2, 0), (0, 2)])
            #expect(try bow.simplified(rule: .nonzero, tolerance: fine) == path([(0, 0), (1, 1), (0, 2)], [(1, 1), (2, 0), (2, 2)]))
            let twice = path(box(0, 0, 3, 3), box(1, 1, 2, 2))
            #expect(try twice.simplified(rule: .nonzero, tolerance: fine) == path(box(0, 0, 3, 3)))
            #expect(try areas(twice.simplified(rule: .evenodd, tolerance: fine)) == [9, -1])
        }

        @Test(arguments: [0.1, 0.01, 0.001])
        func `Curves are met to within the tolerance`(tolerance: Double) throws {
            let one = Geo.Path(Geo.Circle(center: .init([0, 0]), radius: 1))
            let two = Geo.Path(Geo.Circle(center: .init([1, 0]), radius: 1))
            let lens = try one.intersection(two, rule: .nonzero, tolerance: .quantized(tolerance))
            let exact = 2 * Double.pi / 3 - 3.0.squareRoot() / 2
            #expect(lens.subpaths.count == 1)
            #expect(close(area(lens), exact, within: 4.2 * tolerance))
        }

        @Test(arguments: [1e-9, 1, 1e9], [0, 1e6])
        func `Scale and place change nothing`(scale: Double, shift: Double) throws {
            func at(_ ring: [(Double, Double)]) -> Geo.Path { path(ring.map { (($0.0 + shift) * scale, ($0.1 - shift) * scale) }) }
            let union = try at(box(0, 0, 2, 2)).union(at(box(1, 1, 3, 3)), rule: .nonzero, tolerance: fine)
            #expect(union.subpaths.count == 1)
            #expect(union.segmentCount == 7)
            #expect(close(area(union) / (scale * scale), 7, within: 1e-6))
        }

        @Test
        func `A stroke's clean outline is one loop each side`() throws {
            let stroke = Geo.Path.Stroke(width: .quantized(1), join: .round, cap: .butt)
            let circle = Geo.Path(Geo.Circle(center: .init([0, 0]), radius: 3))
            let ring = try circle.stroked(stroke, tolerance: fine).simplified(rule: .nonzero, tolerance: fine)
            #expect(ring.subpaths.count == 2)
            #expect(close(area(ring), Double.pi * (3.5 * 3.5 - 2.5 * 2.5), within: 0.05))
        }

        @Test
        func `An inset moves straight sides by the distance, inward or outward`() throws {
            let square = path(box(0, 0, 10, 10))
            let inner = try square.inset(by: .quantized(1), join: .miter(limit: 4), rule: .nonzero, tolerance: fine)
            #expect(inner == path(box(1, 1, 9, 9)))
            let outer = try square.inset(by: .quantized(-1), join: .miter(limit: 4), rule: .nonzero, tolerance: fine)
            #expect(outer == path(box(-1, -1, 11, 11)))
            let bevel = try square.inset(by: .quantized(-1), join: .bevel, rule: .nonzero, tolerance: fine)
            #expect(close(area(bevel), 142))
            let round = try square.inset(by: .quantized(-1), join: .round, rule: .nonzero, tolerance: fine)
            #expect(close(area(round), 140 + Double.pi, within: 0.01))
            #expect(try square.inset(by: .quantized(0), join: .round, rule: .nonzero, tolerance: fine) == square)
        }

        @Test
        func `An operation that its caller cancels stops with an error, however late the caller asks`() throws {
            let one = Geo.Path(Geo.Circle(center: .init([0, 0]), radius: 3))
            let two = Geo.Path(Geo.Circle(center: .init([1, 0]), radius: 3))
            let operations: [(() -> Bool) throws -> Geo.Path] = [
                { try one.union(two, rule: .nonzero, tolerance: fine, isCancelled: $0) },
                { try one.intersection(two, rule: .nonzero, tolerance: fine, isCancelled: $0) },
                { try one.subtracting(two, rule: .nonzero, tolerance: fine, isCancelled: $0) },
                { try one.difference(symmetric: two, rule: .nonzero, tolerance: fine, isCancelled: $0) },
                { try one.simplified(rule: .nonzero, tolerance: fine, isCancelled: $0) },
                { try one.inset(by: .quantized(1), join: .bevel, rule: .nonzero, tolerance: fine, isCancelled: $0) },
            ]
            for operation in operations {
                var count = 0
                let whole = try operation {
                    count += 1
                    return false
                }
                #expect(!whole.isEmpty)
                #expect(count > 100)
                for limit in [0, 10, count / 2, count - 1] {
                    var asked = 0
                    #expect(throws: Geo.Path.Error.cancelled) {
                        try operation {
                            asked += 1
                            return asked > limit
                        }
                    }
                    #expect(asked == limit + 1)
                }
            }
        }

        @Test
        func `A miter past its limit is cut from edge to edge, or square across at the distance`() throws {
            let square = path(box(0, 0, 10, 10))
            func grown(_ limit: Scale<1, Double>, _ cut: Geo.Path.Stroke.Cut) throws -> Geo.Path {
                try square.inset(by: .quantized(-1), join: .miter(limit: limit), cut: cut, rule: .nonzero, tolerance: fine)
            }
            #expect(close(area(try grown(1, .bevel)), 142))
            let tangent = try grown(1, .tangent)
            let side = 2 - 2.0.squareRoot()
            #expect(corners(tangent.subpaths[0]).count == 8)
            #expect(close(area(tangent), 144 - 2 * side * side))
            #expect(try grown(4, .tangent) == path(box(-1, -1, 11, 11)))
            let hole = try path(box(0, 0, 10, 10), box(3, 3, 7, 7)).inset(
                by: .quantized(1),
                join: .miter(limit: 1),
                cut: .tangent,
                rule: .evenodd,
                tolerance: fine
            )
            #expect(close(area(hole), 64 - 36 + 2 * side * side))
        }

        @Test(arguments: 0..<40)
        func `A turned outline has the corners of the one that is not turned, none where a side runs on`(step: Int) throws {
            let angle = Double(step) * 0.157 + 0.01
            let (sine, cosine) = (Double.sin(angle), Double.cos(angle))
            func turned(_ points: [(Double, Double)]) -> Geo.Path {
                path(points.map { ($0.0 * cosine - $0.1 * sine, $0.0 * sine + $0.1 * cosine) })
            }
            let angled = turned([(0, 0), (8, 0), (8, 4), (4, 4), (4, 8), (0, 8)])
            let inner = try angled.inset(by: .quantized(1), join: .miter(limit: 1), cut: .tangent, rule: .nonzero, tolerance: fine)
            #expect(inner.subpaths.map { corners($0).count } == [7])
            let row = try (0..<6).reduce(Geo.Path(subpaths: [])) { row, place in
                let left = Double(place) / 3
                return try row.union(turned(box(left, 0, left + 1.0 / 3, 1)), rule: .nonzero, tolerance: fine)
            }
            #expect(row.subpaths.map { corners($0).count } == [4])
            #expect(close(area(row), 2))
        }

        @Test(arguments: 0..<60 as Range<UInt64>)
        func `A convex region alone and beside another moves the same way`(seed: UInt64) throws {
            var source = Seeded(state: seed)
            let count = 3 + Int(seed % 8)
            let angles = (0..<count).map { (Double($0) + .random(in: 0...0.7, using: &source)) * 2 * .pi / Double(count) }
            let ring = angles.map { (3 * Double.cos($0), 2 * Double.sin($0)) }
            let alone = path(seed.isMultiple(of: 2) ? ring : ring.reversed())
            let far = path(ring, box(100, 0, 101, 1))
            for distance in [-1.0, -0.2, 0.1, 0.5, 1.1, 3] {
                for cut in Geo.Path.Stroke.Cut.allCases {
                    func moved(_ path: Geo.Path) throws -> [[(x: Double, y: Double)]] {
                        try path.inset(by: .quantized(distance), join: .miter(limit: 1.5), cut: cut, rule: .nonzero, tolerance: fine)
                            .subpaths.map(corners).filter { $0[0].x < 50 }
                    }
                    let (one, two) = (try moved(alone), try moved(far))
                    #expect(one.count == two.count)
                    for (left, right) in zip(one, two) {
                        #expect(left.count == right.count)
                        #expect(zip(left, right).allSatisfy { close($0.x, $1.x) && close($0.y, $1.y) })
                    }
                }
            }
        }

        @Test
        func `An inset narrows a region and widens its hole`() throws {
            let plate = try path(box(0, 0, 10, 10)).subtracting(path(box(4, 4, 6, 6)), rule: .nonzero, tolerance: fine)
            let inner = try plate.inset(by: .quantized(1), join: .miter(limit: 4), rule: .nonzero, tolerance: fine)
            #expect(areas(inner) == [64, -16])
            let outer = try plate.inset(by: .quantized(-1), join: .miter(limit: 4), rule: .nonzero, tolerance: fine)
            #expect(outer == path(box(-1, -1, 11, 11)))
        }

        @Test
        func `An inset splits a region at a narrow neck and empties one it uses up`() throws {
            let bell = path([(0, 0), (4, 0), (4, 1.5), (8, 1.5), (8, 0), (12, 0), (12, 4), (8, 4), (8, 2.5), (4, 2.5), (4, 4), (0, 4)])
            let halves = try bell.inset(by: .quantized(1), join: .miter(limit: 4), rule: .nonzero, tolerance: fine)
            #expect(halves == path(box(1, 1, 3, 3), box(9, 1, 11, 3)))
            #expect(try bell.inset(by: .quantized(2.5), join: .round, rule: .nonzero, tolerance: fine).isEmpty)
        }

        @Test(arguments: [2.0, 0.5, -0.5, -20], [false, true])
        func `A circle's inset is a circle, whatever the join`(distance: Double, miter: Bool) throws {
            let circle = Geo.Path(Geo.Circle(center: .init([0, 0]), radius: 3))
            let join: Geo.Path.Stroke.Join = miter ? .miter(limit: 4) : .bevel
            let result = try circle.inset(by: .quantized(distance), join: join, rule: .nonzero, tolerance: fine)
            #expect(result.subpaths.count == 1)
            for corner in corners(result.subpaths[0]) {
                #expect(close((corner.x * corner.x + corner.y * corner.y).squareRoot(), 3 - distance, within: 1.01e-3))
            }
        }

        @Test
        func `A rounded rectangle grows to a rounded rectangle, and its true corners keep their join`() throws {
            let shape = Geo.Path(Geo.Rectangle(llx: 0, lly: 0, urx: 10, ury: 10), lowerLeft: 0, lowerRight: 2, upperRight: 2, upperLeft: 2)
            let grown = try shape.inset(by: .quantized(-4), join: .miter(limit: 4), rule: .nonzero, tolerance: fine)
            #expect(grown.subpaths.count == 1)
            #expect(grown.subpaths[0].start == .init([-4, -4]))
            #expect(close(area(grown), 18 * 18 - 3 * (4 - Double.pi) * 9, within: 0.05))
            #expect(corners(grown.subpaths[0]).allSatisfy { $0.x <= 14.001 && $0.y <= 14.001 })
        }

        @Test(arguments: 0..<12 as Range<UInt64>)
        func `A round inset keeps the points farther than the distance from the outline`(seed: UInt64) throws {
            var source = Seeded(state: seed)
            let region = scribble(7, using: &source)
            let outline = try region.simplified(rule: .nonzero, tolerance: fine)
            let inner = try region.inset(by: .quantized(0.4), join: .round, rule: .nonzero, tolerance: fine)
            let outer = try region.inset(by: .quantized(-0.4), join: .round, rule: .nonzero, tolerance: fine)
            let shape = Geo.Region.path(outline)
            for _ in 0..<200 {
                let point = Geo.Point<2>([.random(in: -1...11, using: &source), .random(in: -1...11, using: &source)])
                let distance = shape.distance(to: point)
                if abs(distance + 0.4) > 2e-3 { #expect(inner.contains(point, rule: .nonzero) == (distance < -0.4)) }
                if abs(distance - 0.4) > 2e-3 { #expect(outer.contains(point, rule: .nonzero) == (distance < 0.4)) }
            }
        }

        @Test
        func `What cannot be computed is refused by name`() throws {
            let square = path(box(0, 0, 1, 1))
            #expect(throws: Geo.Path.Error.tolerance) { try square.union(square, rule: .nonzero, tolerance: .quantized(0)) }
            #expect(throws: Geo.Path.Error.coordinate) {
                try square.union(path([(0, 0), (.nan, 1), (1, 1)]), rule: .nonzero, tolerance: fine)
            }
            #expect(throws: Geo.Path.Error.width) {
                try square.inset(by: .quantized(.infinity), join: .round, rule: .nonzero, tolerance: fine)
            }
            #expect(throws: Geo.Path.Error.limit) {
                try square.inset(by: .quantized(1), join: .miter(limit: 0.5), rule: .nonzero, tolerance: fine)
            }
        }

        @Test
        func `An inset refuses a tolerance that is not positive and finite, and corners past the largest number`() {
            let square = path(box(0, 0, 4, 4))
            for tolerance in [0, -1, Double.nan, Double.infinity] {
                #expect(throws: Geo.Path.Error.tolerance) {
                    try square.inset(by: 1, join: .bevel, rule: .nonzero, tolerance: .quantized(tolerance))
                }
            }
            let needle = path([(0, 0), (10, 0), (0, 1)])
            let notched = path([(0, 0), (5, 0.25), (10, 0), (0, 1)])
            for shape in [needle, notched] {
                #expect(throws: Geo.Path.Error.coordinate) {
                    try shape.inset(by: -8e307, join: .miter(limit: 100), rule: .nonzero, tolerance: 1)
                }
            }
        }

        @Test
        func `Nothing with nothing still stops when its caller cancels`() {
            let none = Geo.Path(subpaths: [])
            #expect(throws: Geo.Path.Error.cancelled) {
                try none.union(none, rule: .nonzero, tolerance: fine, isCancelled: { true })
            }
        }

        @Test(arguments: [false, true])
        func `A convex ring moves in one pass to its moved corners, counterclockwise from the lowest`(clockwise: Bool) throws {
            typealias Ring = [(x: Double, y: Double, smooth: Bool)]
            let square: Ring = [(4, 0, false), (4, 4, false), (0, 4, false), (0, 0, false)]
            let ring = clockwise ? Array(square.reversed()) : square
            let miter = Geo.Path.Stroke(width: 2, join: .miter(limit: 4), cap: .butt)
            let bevel = Geo.Path.Stroke(width: 2, join: .bevel, cap: .butt)
            func moved(_ ring: Ring, by shift: Double, _ stroke: Geo.Path.Stroke) -> [[Double]]? {
                Geo.Path.Subpath.convex(ring, left: shift, stroke)?.map { [$0.x, $0.y] }
            }
            #expect(moved(ring, by: 1, miter) == [[1, 1], [3, 1], [3, 3], [1, 3]])
            #expect(moved(ring + ring.prefix(1), by: 1, miter) == [[1, 1], [3, 1], [3, 3], [1, 3]])
            #expect(moved(ring, by: -1, miter) == [[-1, -1], [5, -1], [5, 5], [-1, 5]])
            #expect(moved(ring, by: -1, bevel) == [[-1, 0], [0, -1], [4, -1], [5, 0], [5, 4], [4, 5], [0, 5], [-1, 4]])
            #expect(moved(ring, by: 0, miter) == nil)
            #expect(moved(ring, by: 2, miter) == nil)
            #expect(moved(ring, by: 3, miter) == nil)
            #expect(moved(Array(ring.prefix(2)), by: 1, miter) == nil)
            #expect(moved([], by: 1, miter) == nil)
            let kite: Ring = [(0, 0, false), (4, 0, false), (1, 1, false), (0, 4, false)]
            #expect(moved(clockwise ? kite.reversed() : kite, by: 0.1, miter) == nil)
            let flat: Ring = [(0, 0, false), (2, 0, false), (4, 0, false), (0, 4, false)]
            #expect(moved(clockwise ? flat.reversed() : flat, by: 0.1, miter) == nil)
            let flatLast: Ring = [(0, 0, false), (4, 0, false), (0, 4, false), (0, 2, false)]
            #expect(moved(clockwise ? flatLast.reversed() : flatLast, by: 0.1, miter) == nil)
        }

        @Test
        func `A ring that winds twice is not taken for convex`() {
            let star = (0..<5).map { index -> (x: Double, y: Double, smooth: Bool) in
                let angle = Double(index) * 0.8 * Double.pi
                return (Double.cos(angle), Double.sin(angle), false)
            }
            let stroke = Geo.Path.Stroke(width: 2, join: .bevel, cap: .butt)
            #expect(Geo.Path.Subpath.convex(star, left: 0.01, stroke) == nil)
            #expect(Geo.Path.Subpath.convex(star.reversed(), left: 0.01, stroke) == nil)
        }

        @Test
        func `A moved loop runs over the corner where it turns inward, and straight on where a side does`() {
            typealias Ring = [(x: Double, y: Double, smooth: Bool)]
            let stroke = Geo.Path.Stroke(width: 2, join: .bevel, cap: .butt)
            func moved(_ loop: Ring, by shift: Double) -> [[Double]] {
                Geo.Path.Subpath.moved(loop, left: shift, stroke, tolerance: 0.01).map { [$0.x, $0.y] }
            }
            let square: Ring = [(0, 0, false), (2, 0, false), (4, 0, false), (4, 4, false), (0, 4, false)]
            #expect(
                moved(square, by: 1)
                    == [[1, 0], [0, 0], [0, 1], [2, 1], [4, 1], [4, 0], [3, 0], [3, 4], [4, 4], [4, 3], [0, 3], [0, 4], [1, 4]]
            )
            #expect(moved(square, by: -1) == [[-1, 0], [0, -1], [2, -1], [4, -1], [5, 0], [5, 4], [4, 5], [0, 5], [-1, 4]])
            #expect(moved([], by: 1).isEmpty)
        }

        @Test
        func `A corner beside a rounded one is rounded when it turns at most twice as far`() {
            typealias Ring = [(x: Double, y: Double, smooth: Bool)]
            func eased(_ loop: Ring) -> [Bool] { Geo.Path.eased(loop).map(\.smooth) }
            let square: Ring = [(0, 0, false), (4, 0, true), (4, 4, false), (0, 4, false)]
            #expect(eased(square) == [true, true, true, false])
            let blunt: Ring = [(0, 0, false), (4, 0, false), (6, 1, true), (7, 4, false), (0, 4, false)]
            #expect(eased(blunt) == [false, true, true, false, false])
            let sharp: Ring = [(0, 0, false), (4, 0, true), (8, 1, false), (0, 4, false)]
            #expect(eased(sharp) == [false, true, false, false])
            #expect(eased([(0, 0, false), (4, 0, true)]) == [true, true])
            #expect(eased([(1, 1, true)]) == [true])
            #expect(eased([]).isEmpty)
        }
    }
#endif
