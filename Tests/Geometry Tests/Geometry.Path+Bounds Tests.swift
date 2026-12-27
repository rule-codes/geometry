#if Affine
    @testable import Geometry
    import Numeric
    import Testing

    private typealias Geo = Geometry<Double, Void>

    private func at(_ x: Double, _ y: Double) -> Geo.Point<2> { .init([x, y]) }

    private func plain(_ path: Geo.Path) -> Geo.Rectangle? {
        let beziers = path.beziers.flatMap { $0 }
        guard let first = beziers.first?.boundingBoxConservative else { return nil }
        return beziers.dropFirst().reduce(first) { box, bezier in box.union(bezier.boundingBoxConservative) }
    }

    private func bits(_ box: Geo.Rectangle?) -> [UInt64]? {
        box.map { [$0.llx.underlying.bitPattern, $0.lly.underlying.bitPattern, $0.urx.underlying.bitPattern, $0.ury.underlying.bitPattern] }
    }

    private func line(_ a: Geo.Point<2>, _ b: Geo.Point<2>) -> Geo.Path.Segment { .line(.init(start: a, end: b)) }

    @Suite
    struct `Bounds Tests` {
        @Test
        func `A path's box, read in place, is bit for bit the box of its Béziers`() throws {
            let arc = try #require(Geo.Arc(center: at(1, 1), radius: 2, start: .zero, end: Angle.Radian.Value(_unchecked: 2.5)))
            let curve = Geo.Bezier.cubic(from: at(0, 0), control1: at(-3, 4), control2: at(5, -2), to: at(2, 2))
            let paths: [Geo.Path] = [
                .init(subpaths: []),
                .init(subpaths: [.init(start: at(1, 1), segments: [])]),
                .init(subpaths: [.init(start: at(0, 0), segments: [line(at(0, 0), at(3, -1)), line(at(3, -1), at(-2, 5))])]),
                .init(subpaths: [.init(start: at(0, 0), segments: [line(at(0, 0), at(3, -1)), line(at(3, -1), at(-2, 5))], isClosed: true)]),
                .init(subpaths: [.init(start: at(9, 9), segments: [line(at(0, 0), at(3, -1))], isClosed: true)]),
                .init(subpaths: [.init(start: at(3, 1), segments: [.arc(arc)], isClosed: true)]),
                .init(subpaths: [
                    .init(start: at(0, 0), segments: [.bezier(curve), line(at(2, 2), at(7, 0))], isClosed: true),
                    .init(start: at(-0.0, 0), segments: [line(at(-0.0, 0), at(0, -0.0))]),
                ]),
                .init(subpaths: [.init(start: at(0, 0), segments: [line(at(0, 0), at(.nan, 1)), line(at(.nan, 1), at(4, 4))], isClosed: true)]),
                Geo.Path(Geo.Rectangle(llx: 0, lly: 0, urx: 10, ury: 6), radius: 2),
            ]
            for path in paths {
                #expect(bits(path.boundingBox) == bits(plain(path)))
            }
        }

        @Test
        func `An arc of any kind and direction is in the box, one with no sweep adds nothing`() throws {
            func turn(_ angle: Double) -> Angle.Radian.Value<Double> { .init(_unchecked: angle) }
            for (start, end) in [(0.0, 1.5), (1.5, 0), (2, 5), (3.2, 6), (0.3, 12), (4, 4)] {
                let round = try #require(Geo.Arc(center: at(1, 1), radius: 2, start: turn(start), end: turn(end)))
                let long = try #require(
                    Geo.Ellipse.Arc(center: at(1, 1), semiaxes: .init(major: 3, minor: 1), orientation: turn(0.4), start: turn(start), end: turn(end))
                )
                for segment in [Geo.Path.Segment.arc(round), .ellipticalArc(long)] {
                    let path = Geo.Path(subpaths: [.init(start: at(1, 1), segments: [segment], isClosed: true)])
                    #expect(bits(path.boundingBox) == bits(plain(path)))
                    #expect((path.boundingBox == nil) == (start == end))
                }
            }
        }
    }
#endif
