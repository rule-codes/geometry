#if Affine
    import Direction
    @testable import Geometry
    import Testing

    private typealias Geo = Geometry<Double, Void>

    private func at(_ x: Double, _ y: Double) -> Geo.Point<2> { .init([x, y]) }

    private func square(_ low: Double, _ high: Double, clockwise: Bool = false) throws(Geo.Polygon.Error) -> Geo.Polygon {
        let corners = [at(low, low), at(high, low), at(high, high), at(low, high)]
        return try Geo.Polygon(vertices: clockwise ? corners.reversed() : corners)
    }

    private func corners(_ subpath: Geo.Path.Subpath) throws(Geo.Polygon.Error) -> Geo.Polygon {
        try Geo.Polygon(vertices: [subpath.start] + subpath.segments.compactMap(\.end))
    }

    @Suite
    struct `Geometry.Path+Polygons Tests` {
        @Test
        func `Each polygon is a closed subpath, in order, as polygon(vertices:) makes it`() throws {
            let first = try square(0, 1)
            let second = try square(2, 3, clockwise: true)
            let path = Geo.Path([first, second])
            #expect(path.subpaths.count == 2)
            #expect(path.subpaths[0] == Geo.Path.polygon(vertices: first.vertices)?.subpaths[0])
            #expect(path.subpaths[1] == Geo.Path.polygon(vertices: second.vertices)?.subpaths[0])
        }

        @Test
        func `With a winding every subpath runs that way from the polygon's own first vertex`() throws {
            let polygons = [try square(0, 2), try square(1, 3, clockwise: true), try square(5, 6, clockwise: true)]
            let counterclockwise = Geo.Path(polygons, winding: .counterclockwise)
            let counterclockwiseCorners = try counterclockwise.subpaths.map { subpath throws(Geo.Polygon.Error) in try corners(subpath) }
            #expect(counterclockwiseCorners.allSatisfy { $0.isCounterClockwise })
            let clockwise = Geo.Path(polygons, winding: .clockwise)
            let clockwiseCorners = try clockwise.subpaths.map { subpath throws(Geo.Polygon.Error) in try corners(subpath) }
            #expect(clockwiseCorners.allSatisfy { $0.isClockwise })
            for (polygon, subpath) in zip(polygons, counterclockwise.subpaths) {
                #expect(subpath.start == polygon.vertices[0])
                #expect(try corners(subpath).area == polygon.area)
            }
        }

        @Test
        func `Under nonzero the normalised path fills the union of overlapping polygons`() throws {
            let polygons = [try square(0, 2), try square(1, 3, clockwise: true)]
            let union = Geo.Path(polygons, winding: .counterclockwise)
            let raw = Geo.Path(polygons)
            let overlap = at(1.5, 1.5)
            for point in [overlap, at(0.5, 0.5), at(2.5, 2.5)] {
                #expect(union.contains(point, rule: .nonzero))
            }
            #expect(!union.contains(at(2.5, 0.5), rule: .nonzero))
            #expect(!raw.contains(overlap, rule: .nonzero))
            #expect(!union.contains(overlap, rule: .evenodd))
        }

        @Test
        func `A polygon of zero area is left as it is`() throws {
            let flat = try Geo.Polygon(vertices: [at(0, 0), at(1, 0), at(2, 0)])
            #expect(Geo.Path([flat], winding: .clockwise) == Geo.Path([flat]))
        }

        @Test
        func `A bounding box culls: it meets a rectangle it overlaps or touches, not one apart from it`() throws {
            let triangle = try Geo.Polygon(vertices: [at(0, 0), at(4, 0), at(0, 4)])
            let box = triangle.boundingBox
            #expect(box.intersects(Geo.Rectangle(llx: 3, lly: 3, urx: 5, ury: 5)))
            #expect(box.intersects(Geo.Rectangle(llx: 4, lly: 4, urx: 5, ury: 5)))
            #expect(!box.intersects(Geo.Rectangle(llx: 4.5, lly: 0, urx: 5, ury: 1)))
            let path = try #require(Geo.Path([triangle]).boundingBox)
            #expect(path.intersects(Geo.Rectangle(llx: 3, lly: 3, urx: 5, ury: 5)))
        }
    }
#endif
