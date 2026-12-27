#if Affine
    import Direction
    import Geometry
    import Testing

    private typealias Geo = Geometry<Double, Void>

    private let half = 0x1p39

    private let fine = Geo.Length.quantized(1e-3)

    private func path(_ rings: [(Double, Double)]...) -> Geo.Path {
        .init(subpaths: rings.compactMap { ring in Geo.Path.polygon(vertices: ring.map { .init([$0.0, $0.1]) })?.subpaths[0] })
    }

    private func dot(_ x: Double, _ y: Double) -> [(Double, Double)] { [(x, y), (x, y), (x, y)] }

    private let frame = path(dot(-half, -half), dot(half, half))

    private func joined(_ paths: Geo.Path...) throws -> Geo.Path {
        try Geo.Path(subpaths: paths.flatMap(\.subpaths)).union(frame, rule: .nonzero, tolerance: fine)
    }

    private func areas(_ path: Geo.Path) -> [Double] {
        path.subpaths.map { subpath in
            let corners = [subpath.start] + subpath.segments.compactMap(\.end)
            return zip(corners, corners.dropFirst() + corners.prefix(1)).reduce(0) { $0 + $1.0[0] * $1.1[1] - $1.1[0] * $1.0[1] } / 2
        }
    }

    @Suite
    struct `Arrangement Tests` {
        @Test
        func `A gap of one step between two regions closes, above or beside`() throws {
            let above = try joined(path([(0, 0), (1000, 203), (1000, 303), (0, 100)], [(0, 101), (1000, 304), (1000, 404), (0, 201)]))
            #expect(above == path([(0, 0), (1000, 203), (1000, 404), (0, 201)]))
            let beside = try joined(path([(0, 0), (100, 10), (100, 100)], [(101, 10), (200, 150), (101, 100)]))
            #expect(beside == path([(0, 0), (100, 10), (200, 150), (100, 100)]))
        }

        @Test
        func `A gap of two steps stays`() throws {
            let two = path([(0, 0), (100, 0), (100, 100), (0, 100)], [(102, 0), (200, 0), (200, 100), (102, 100)])
            #expect(try joined(two) == two)
        }

        @Test
        func `A ring that is one point moves no corner of a region`() throws {
            let region = path([(0, 0), (100, 0), (200, 30), (200, 200), (0, 200)])
            #expect(try joined(region, path(dot(103, 1))) == region)
        }

        @Test
        func `A region about ten steps wide is rounding, and leaves nothing`() throws {
            #expect(try joined(path([(0, 2), (1, 13), (12, 3), (12, 1)])).isEmpty)
            #expect(try joined(path([(7, 9), (6, 5), (2, 10)], [(17, 14), (14, 1), (5, 10), (6, 10)])).isEmpty)
        }

        @Test
        func `A region whose corner touches another's side stays a loop of its own`() throws {
            let result = try joined(path([(0, 0), (400, 400), (200, 0)], [(0, 200), (100, 100), (100, 300)]))
            #expect(result == path([(0, 0), (200, 0), (400, 400)], [(0, 200), (100, 100), (100, 300)]))
        }

        @Test
        func `Regions with one lowest corner follow each other counterclockwise`() throws {
            let (low, high) = ([(0.0, 0.0), (40, 10), (40, 20)], [(0.0, 0.0), (40, 30), (40, 40)])
            #expect(try path(low, high).simplified(rule: .nonzero, tolerance: fine) == path(low, high))
            #expect(try path(high, low).simplified(rule: .nonzero, tolerance: fine) == path(low, high))
        }

        @Test
        func `A hole that touches both sides of a region parts it in two`() throws {
            let plate = path([(0, 0), (60, 0), (60, 60), (0, 60)])
            let hole = path([(0, 30), (30, 10), (60, 30), (30, 50)])
            let parts = try plate.subtracting(hole, rule: .nonzero, tolerance: fine)
            #expect(areas(parts) == [1200, 1200])
        }

        @Test
        func `A circle drawn twice, one step apart, is moved outward as one circle`() throws {
            let step = 0x1p-38
            let one = Geo.Path(Geo.Circle(center: .init([0, 0]), radius: 3))
            let two = Geo.Path(Geo.Circle(center: .init([step, 0]), radius: 3))
            func grown(_ path: Geo.Path) throws -> Geo.Path {
                try path.inset(by: .quantized(-1), join: .bevel, rule: .nonzero, tolerance: .quantized(0.01))
            }
            #expect(try grown(Geo.Path(subpaths: one.subpaths + two.subpaths)).segmentCount == grown(one).segmentCount)
        }

        @Test(arguments: [(2.0).nextDown, 0x1p1023])
        func `Regions as wide as the grid meet where their sides cross`(reach: Double) throws {
            let lower = path([(-reach, -reach), (reach, -reach), (reach, reach)])
            let upper = path([(-reach, reach), (-reach, -reach), (reach, -reach)])
            let both = try lower.intersection(upper, rule: .nonzero, tolerance: fine)
            #expect(both.subpaths.count == 1)
            let corners = try #require(both.subpaths.first).segments.compactMap(\.end)
            let expected = [(reach, -reach), (0, 0)]
            #expect(corners.count == 2)
            for (corner, place) in zip(corners, expected) {
                #expect(abs(corner[0] / reach - place.0 / reach) < 1e-11 && abs(corner[1] / reach - place.1 / reach) < 1e-11)
            }
        }

        @Test
        func `Every corner of a result is a whole number of steps from zero`() throws {
            let one = path([(0.1, 0.2), (7.3, 1.1), (3.9, 8.7)])
            let two = path([(1.7, 6.1), (5.3, 0.3), (8.9, 7.7)])
            let result = try one.difference(symmetric: two, rule: .nonzero, tolerance: fine)
            let corners = result.subpaths.flatMap { [$0.start] + $0.segments.compactMap(\.end) }
            let places = corners.map { $0[0] } + corners.map { $0[1] }
            #expect(places.count > 10)
            #expect(places.allSatisfy { ($0 * 0x1p37).rounded() == $0 * 0x1p37 })
        }

        @Test
        func `A region of the smallest size, or of no width, is empty`() throws {
            let least = Double.leastNonzeroMagnitude
            #expect(try path([(0, 0), (least, 0), (least, least)]).simplified(rule: .nonzero, tolerance: fine).isEmpty)
            #expect(try path([(1, 0), (1, 5), (1, 3)]).simplified(rule: .nonzero, tolerance: fine).isEmpty)
        }

        @Test
        func `An operation asks its caller to cancel at each side, three times over`() throws {
            var asked = 0
            _ = try path([(0, 0), (4, 0), (4, 4), (0, 4)]).simplified(rule: .nonzero, tolerance: fine) {
                asked += 1
                return false
            }
            #expect(asked > 3 * 4)
        }
    }
#endif
