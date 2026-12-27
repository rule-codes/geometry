#if Affine
    import Direction
    @testable import Geometry
    import Matrix
    import Numeric
    import Scale
    import Testing
    import Vector

    private enum Font {}
    private enum Page {}

    private typealias Geo = Geometry<Double, Void>
    private typealias Map = Matrix<2, 3, Double>

    private func at(_ x: Double, _ y: Double) -> Geo.Point<2> { .init([x, y]) }

    private func near(_ a: Geo.Point<2>, _ b: Geo.Point<2>, within tolerance: Double = 1e-9) -> Bool {
        abs(a[0] - b[0]) <= tolerance && abs(a[1] - b[1]) <= tolerance
    }

    private func line(_ x0: Double, _ y0: Double, _ x1: Double, _ y1: Double) -> Geo.Path.Segment {
        .line(.init(start: at(x0, y0), end: at(x1, y1)))
    }

    private func polygon(_ corners: [(Double, Double)]) -> Geo.Path.Subpath {
        var segments: [Geo.Path.Segment] = []
        for index in corners.indices.dropFirst() {
            segments.append(line(corners[index - 1].0, corners[index - 1].1, corners[index].0, corners[index].1))
        }
        return .init(start: at(corners[0].0, corners[0].1), segments: segments, isClosed: true)
    }

    private func square(_ low: Double, _ high: Double, clockwise: Bool = false) -> Geo.Path.Subpath {
        let corners = [(low, low), (high, low), (high, high), (low, high)]
        return polygon(clockwise ? corners.reversed() : corners)
    }

    private func circle(radius: Double, turns: Double = 1) -> Geo.Path.Subpath? {
        Geo.Arc(center: at(0, 0), radius: .quantized(radius), start: .zero, end: Angle.Radian.Value(_unchecked: 2 * Double.pi * turns))
            .map { .init(start: at(radius, 0), segments: [.arc($0)], isClosed: true) }
    }

    private let maps: [Map] = [
        Map(rows: [[1, 0, 0], [0, 1, 0]]),
        Map(rows: [[0, -1, 3], [1, 0, -2]]),
        Map(rows: [[3, 0, 1], [0, 0.5, 2]]),
        Map(rows: [[1, 2, -4], [0, 1, 7]]),
        Map(rows: [[1, 0, 0], [0, -1, 5]]),
        Map(rows: [[2, -1, 0.5], [0.75, 3, -6]]),
        Map(rows: [[-0.3, 1.7, 2], [1.1, 0.4, 0]]),
    ]

    private let parameters: [Double] = [0, 0.125, 0.25, 0.5, 0.75, 1]

    enum `Geometry.Path Tests` {}

    extension `Geometry.Path Tests` {
        @Suite
        struct `A rectangle and a circle are paths of one closed subpath` {
            @Test
            func `A rectangle is its four sides from its lower-left corner, counterclockwise`() {
                let path = Geo.Path(Geo.Rectangle(llx: 1, lly: 2, urx: 5, ury: 4))
                #expect(path.subpaths.count == 1)
                #expect(path.subpaths[0].isClosed)
                #expect(path.subpaths[0].start == at(1, 2))
                #expect(path.subpaths[0].segments == [line(1, 2, 5, 2), line(5, 2, 5, 4), line(5, 4, 1, 4), line(1, 4, 1, 2)])
                #expect(path.winding(around: at(3, 3)) == 1)
                #expect(path == Geo.Path(Geo.Rectangle(llx: 1, lly: 2, urx: 5, ury: 4), radius: 0))
                #expect(path == Geo.Path(Geo.Rectangle(llx: 1, lly: 2, urx: 5, ury: 4), radius: -3))
                #expect(path == Geo.Path(Geo.Rectangle(llx: 1, lly: 2, urx: 5, ury: 4), radius: .quantized(Double.nan)))
            }

            @Test
            func `A radius rounds each corner with a quarter circle that touches both sides`() throws {
                let rectangle = Geo.Rectangle(llx: 0, lly: 0, urx: 10, ury: 6)
                let path = Geo.Path(rectangle, radius: 2)
                let subpath = try #require(path.subpaths.first)
                #expect(path.subpaths.count == 1 && subpath.isClosed && subpath.segments.count == 8)
                #expect(subpath.start == at(2, 0))
                var pen = subpath.start
                for segment in subpath.segments {
                    #expect(near(try #require(segment.start), pen))
                    pen = try #require(segment.end)
                }
                #expect(near(pen, subpath.start))
                let centres = [at(8, 2), at(8, 4), at(2, 4), at(2, 2)]
                let arcs = subpath.segments.compactMap { segment -> Geo.Arc? in
                    if case .arc(let arc) = segment { return arc }
                    return nil
                }
                #expect(arcs.map(\.center) == centres)
                #expect(arcs.allSatisfy { $0.radius.value == 2 && $0.isCounterClockwise && abs($0.sweep.underlying - Double.pi / 2) < 1e-12 })
                let box = try #require(path.boundingBox)
                #expect(near(at(box.llx.underlying, box.lly.underlying), at(0, 0)) && near(at(box.urx.underlying, box.ury.underlying), at(10, 6)))
                #expect(path.contains(at(5, 3), rule: .nonzero))
                #expect(path.contains(at(0.1, 3), rule: .nonzero) && path.contains(at(5, 5.9), rule: .nonzero))
                #expect(path.contains(at(0.7, 0.7), rule: .nonzero))
                #expect(!path.contains(at(0.5, 0.5), rule: .nonzero))
                #expect(!path.contains(at(9.5, 5.5), rule: .nonzero) && !path.contains(at(9.5, 0.5), rule: .nonzero) && !path.contains(at(0.5, 5.5), rule: .nonzero))
                #expect(Geo.Path(rectangle).contains(at(0.5, 0.5), rule: .nonzero))
            }

            @Test
            func `A radius is held to half the shorter side`() throws {
                let pill = Geo.Path(Geo.Rectangle(llx: 0, lly: 0, urx: 10, ury: 4), radius: 100)
                #expect(pill == Geo.Path(Geo.Rectangle(llx: 0, lly: 0, urx: 10, ury: 4), radius: 2))
                let flat = try pill.flattened(tolerance: 0.001)
                let reach = flat.subpaths[0].segments.compactMap(\.end).map { point -> Double in
                    let x = Swift.min(Swift.max(point[0], 2), 8)
                    return ((point[0] - x) * (point[0] - x) + (point[1] - 2) * (point[1] - 2)).squareRoot()
                }
                #expect(reach.allSatisfy { abs($0 - 2) < 0.002 })
            }

            @Test
            func `A circle is its full arc from its rightmost point`() throws {
                let path = Geo.Path(Geo.Circle(center: at(3, -1), radius: 2))
                #expect(path.subpaths.count == 1)
                #expect(path.subpaths[0].isClosed)
                #expect(path.subpaths[0].start == at(5, -1))
                let full = try #require(Geo.Arc.circle(center: at(3, -1), radius: 2))
                #expect(path.subpaths[0].segments == [.arc(full)])
                #expect(path.contains(at(3, -1), rule: .nonzero) && path.contains(at(4.4, -2.4), rule: .nonzero))
                #expect(!path.contains(at(4.5, -2.5), rule: .nonzero))
                let flat = try path.flattened(tolerance: 0.001)
                let distances = flat.subpaths[0].segments.compactMap(\.end).map { point in
                    ((point[0] - 3) * (point[0] - 3) + (point[1] + 1) * (point[1] + 1)).squareRoot()
                }
                #expect(distances.allSatisfy { abs($0 - 2) < 1e-9 })
            }

            @Test
            func `Each corner can have its own radius, and a square corner has no arc`() throws {
                let rectangle = Geo.Rectangle(llx: 0, lly: 0, urx: 10, ury: 6)
                let path = Geo.Path(rectangle, lowerLeft: 2, lowerRight: 2, upperRight: 0, upperLeft: 0)
                let subpath = try #require(path.subpaths.first)
                #expect(path.subpaths.count == 1 && subpath.isClosed && subpath.segments.count == 6)
                #expect(subpath.start == at(2, 0))
                #expect(subpath.segments[2] == line(10, 2, 10, 6))
                #expect(subpath.segments[3] == line(10, 6, 0, 6))
                #expect(subpath.segments[4] == line(0, 6, 0, 2))
                var pen = subpath.start
                for segment in subpath.segments {
                    #expect(near(try #require(segment.start), pen))
                    pen = try #require(segment.end)
                }
                #expect(near(pen, subpath.start))
                #expect(!path.contains(at(0.5, 0.5), rule: .nonzero) && !path.contains(at(9.5, 0.5), rule: .nonzero))
                #expect(path.contains(at(0.1, 5.9), rule: .nonzero) && path.contains(at(9.9, 5.9), rule: .nonzero))
            }

            @Test
            func `One radius for every corner is the uniform rectangle, and corners are held to half the shorter side`() {
                let rectangle = Geo.Rectangle(llx: 1, lly: 2, urx: 9, ury: 5)
                for radius: Geo.Radius in [0, 1, 1.5, 100, -1, .quantized(Double.nan)] {
                    let each = Geo.Path(rectangle, lowerLeft: radius, lowerRight: radius, upperRight: radius, upperLeft: radius)
                    #expect(each == Geo.Path(rectangle, radius: radius))
                }
                let held = Geo.Path(rectangle, lowerLeft: 100, lowerRight: 0, upperRight: -2, upperLeft: .quantized(Double.nan))
                #expect(held == Geo.Path(rectangle, lowerLeft: 1.5, lowerRight: 0, upperRight: 0, upperLeft: 0))
            }

            @Test
            func `A loop is a closed cubic Bézier through each vertex in turn`() throws {
                let vertices = [at(0, 0), at(4, 0), at(4, 3), at(1, 4)]
                let path = try #require(Geo.Path.loop(through: vertices))
                let subpath = try #require(path.subpaths.first)
                #expect(path.subpaths.count == 1 && subpath.isClosed && subpath.start == vertices[0])
                #expect(subpath.segments.count == 4)
                for (index, segment) in subpath.segments.enumerated() {
                    #expect(segment.start == vertices[index])
                    #expect(segment.end == vertices[(index + 1) % 4])
                }
                let first = Geo.Bezier.cubic(
                    from: at(0, 0),
                    control1: at((4 - 1) / 6.0, (0 - 4) / 6.0),
                    control2: at(4 - (4 - 0) / 6.0, 0 - (3 - 0) / 6.0),
                    to: at(4, 0)
                )
                #expect(subpath.segments[0] == .bezier(first))
                #expect(Geo.Path.loop(through: [at(0, 0), at(1, 1)]) == nil)
            }

            @Test
            func `A line takes two vertices, an outline and a loop three`() throws {
                let corners = [at(0, 0), at(3, 0), at(0, 3)]
                #expect(Geo.Path.polyline(vertices: Array(corners.prefix(1))) == nil)
                #expect(try #require(Geo.Path.polyline(vertices: Array(corners.prefix(2)))).subpaths[0].segments == [line(0, 0, 3, 0)])
                #expect(Geo.Path.polygon(vertices: Array(corners.prefix(2))) == nil)
                #expect(try #require(Geo.Path.polygon(vertices: corners)).segmentCount == 2)
                #expect(Geo.Path.loop(through: Array(corners.prefix(2))) == nil)
                let loop = try #require(Geo.Path.loop(through: corners))
                #expect(loop.segmentCount == 3 && loop.subpaths[0].segments.map(\.start) == corners)
                #expect(loop.subpaths[0].segments.map(\.end) == [corners[1], corners[2], corners[0]])
            }

            @Test
            func `A loop turns smoothly through each vertex`() throws {
                let vertices = (0..<7).map { index -> Geo.Point<2> in
                    let angle = 2 * Double.pi * Double(index) / 7
                    return at(3 * Double.cos(angle), 2 * Double.sin(angle))
                }
                let segments = try #require(Geo.Path.loop(through: vertices)?.subpaths.first?.segments)
                let curves = segments.compactMap { segment -> Geo.Bezier? in
                    if case .bezier(let curve) = segment { return curve }
                    return nil
                }
                #expect(curves.count == 7)
                for index in curves.indices {
                    let leaving = curves[(index + 1) % 7].controlPoints
                    let arriving = curves[index].controlPoints
                    let vertex = leaving[0]
                    let outgoing = (leaving[1][0] - vertex[0], leaving[1][1] - vertex[1])
                    let incoming = (vertex[0] - arriving[2][0], vertex[1] - arriving[2][1])
                    #expect(abs(outgoing.0 - incoming.0) < 1e-12 && abs(outgoing.1 - incoming.1) < 1e-12)
                }
            }
        }
    }

    extension `Geometry.Path Tests` {
        @Suite
        struct `An affine map moves a path point by point` {
            @Test
            func `A point is the matrix applied to it, tagged with the target space`() {
                let map = Map(rows: [[2, -1, 0.5], [0.75, 3, -6]])
                let source = Geometry<Double, Font>.Point<2>([4, 8])
                let image: Geometry<Double, Page>.Point<2> = source.transformed(by: map, to: Page.self)
                #expect(image == Geometry<Double, Page>.Point<2>([0.5, 21]))
                #expect(image.coordinates[0] == map.applied(to: Vector([4, 8]))[0])
                #expect(source.transformed(by: map) == Geometry<Double, Font>.Point<2>([0.5, 21]))
            }

            @Test(arguments: maps)
            func `A Bézier curve maps control point by control point and stays the same curve`(map: Matrix<2, 3, Double>) throws {
                let curve = Geo.Bezier.cubic(from: at(0, 0), control1: at(1, 3), control2: at(4, -2), to: at(5, 1))
                let image = curve.transformed(by: map)
                #expect(image.controlPoints == curve.controlPoints.map { $0.transformed(by: map) })
                for parameter in parameters {
                    let moved = curve.point(at: Scale(parameter)).transformed(by: map)
                    #expect(near(image.point(at: Scale(parameter)), moved))
                }
            }

            @Test(arguments: maps)
            func `An elliptical arc maps to the elliptical arc through the moved points`(map: Matrix<2, 3, Double>) throws {
                let arcs = [
                    try #require(
                        Geo.Ellipse.Arc(
                            center: at(1, -2),
                            semiaxes: .init(major: 3, minor: 1.5),
                            orientation: Angle.Radian.Value(_unchecked: 0.4),
                            start: Angle.Radian.Value(_unchecked: 0.3),
                            end: Angle.Radian.Value(_unchecked: 2.9)
                        )
                    ),
                    try #require(
                        Geo.Ellipse.Arc(center: at(0, 0), semiaxes: .init(major: 1, minor: 2), orientation: .zero, start: Angle.Radian.Value(_unchecked: 1), end: Angle.Radian.Value(_unchecked: -8))
                    ),
                ]
                for arc in arcs {
                    let image = try #require(arc.transformed(by: map))
                    for parameter in parameters {
                        #expect(near(image.point(at: Scale(parameter)), arc.point(at: Scale(parameter)).transformed(by: map)))
                    }
                    #expect(image.semiaxes.major.value >= image.semiaxes.minor.value)
                    #expect(image.semiaxes.minor.value >= 0)
                }
            }

            @Test
            func `A reflection reverses the sweep and a rotation keeps it`() throws {
                let arc = try #require(Geo.Ellipse.Arc(center: at(0, 0), semiaxes: .init(major: 2, minor: 1), orientation: .zero, start: .zero, end: Angle.Radian.Value(_unchecked: 1)))
                #expect(arc.isCounterClockwise)
                #expect(arc.transformed(by: Map(rows: [[0, -1, 0], [1, 0, 0]]))?.isCounterClockwise == true)
                #expect(arc.transformed(by: Map(rows: [[1, 0, 0], [0, -1, 0]]))?.isCounterClockwise == false)
            }

            @Test(arguments: maps)
            func `A circular arc maps to an elliptical arc through the moved points`(map: Matrix<2, 3, Double>) throws {
                let arc = try #require(Geo.Arc(center: at(2, 1), radius: 3, start: Angle.Radian.Value(_unchecked: -0.5), end: Angle.Radian.Value(_unchecked: 4)))
                let image = try #require(arc.transformed(by: map))
                for parameter in parameters {
                    #expect(near(image.point(at: Scale(parameter)), arc.point(at: Scale(parameter)).transformed(by: map)))
                }
            }

            @Test
            func `A circular arc read as an elliptical arc has the same points`() throws {
                let arc = try #require(Geo.Arc(center: at(2, 1), radius: 3, start: Angle.Radian.Value(_unchecked: -0.5), end: Angle.Radian.Value(_unchecked: 4)))
                let ellipse = Geo.Ellipse.Arc(arc)
                for parameter in parameters {
                    #expect(near(ellipse.point(at: Scale(parameter)), arc.point(at: Scale(parameter))))
                }
                #expect(ellipse.start == arc.start)
                #expect(ellipse.end == arc.end)
            }

            @Test
            func `A singular map flattens an arc onto a segment and still moves its points`() throws {
                let map = Map(rows: [[1, 2, 1], [2, 4, 0]])
                let arc = try #require(Geo.Arc(center: at(0, 0), radius: 1, start: .zero, end: Angle.Radian.Value(_unchecked: 5)))
                let image = try #require(arc.transformed(by: map))
                #expect(abs(image.semiaxes.minor.value) < 1e-12)
                for parameter in parameters {
                    #expect(near(image.point(at: Scale(parameter)), arc.point(at: Scale(parameter)).transformed(by: map)))
                }
            }

            @Test
            func `A path keeps its subpaths, their order, their closedness and its lines and curves`() throws {
                let curve = Geo.Bezier.quadratic(from: at(1, 0), control: at(2, 2), to: at(3, 0))
                let arc = try #require(Geo.Arc(center: at(0, 0), radius: 1, start: .zero, end: .pi.full))
                let ellipse = try #require(Geo.Ellipse.Arc(center: at(0, 0), semiaxes: .init(major: 2, minor: 1), orientation: .zero, start: .zero, end: .pi.half))
                let path = Geo.Path(subpaths: [
                    .init(start: at(0, 0), segments: [line(0, 0, 1, 0), .bezier(curve)], isClosed: true),
                    .init(start: at(1, 0), segments: [.arc(arc), .ellipticalArc(ellipse)], isClosed: false),
                    .init(start: at(9, 9), segments: [], isClosed: false),
                ])
                let map = Map(rows: [[2, 0, 10], [0, 3, 20]])
                let image: Geometry<Double, Page>.Path = path.transformed(by: map, to: Page.self)
                #expect(image.subpaths.map(\.isClosed) == [true, false, false])
                #expect(image.subpaths.map(\.segments.count) == [2, 2, 0])
                #expect(image.subpaths.map(\.start) == [.init([10, 20]), .init([12, 20]), .init([28, 47])])
                #expect(image.subpaths[0].segments[0] == .line(.init(start: .init([10, 20]), end: .init([12, 20]))))
                #expect(image.subpaths[0].segments[1] == .bezier(curve.transformed(by: map, to: Page.self)))
                #expect(image.subpaths[1].segments[0] == .ellipticalArc(try #require(arc.transformed(by: map, to: Page.self))))
                #expect(image.subpaths[1].segments[1] == .ellipticalArc(try #require(ellipse.transformed(by: map, to: Page.self))))
            }

            @Test
            func `An arc that a map takes past the largest number becomes the line between its moved ends`() throws {
                let arc = try #require(Geo.Arc(center: at(0, 0), radius: 1, start: .zero, end: Angle.Radian.Value(_unchecked: 1)))
                let map = Map(rows: [[1e200, 0, 0], [0, 1e200, 0]])
                let moved = Geo.Path.Segment.arc(arc).transformed(by: map)
                guard case .line(let line) = moved else {
                    Issue.record("\(moved) is no line")
                    return
                }
                #expect(line.start == arc.point(at: 0).transformed(by: map) && line.end == arc.point(at: 1).transformed(by: map))
            }

            @Test
            func `An elliptical arc converts to curves from its start to its end`() throws {
                let arc = try #require(
                    Geo.Ellipse.Arc(center: at(1, 2), semiaxes: .init(major: 3, minor: 1), orientation: .zero, start: .zero, end: Angle.Radian.Value(_unchecked: 2))
                )
                let segment = Geo.Path.Segment.ellipticalArc(arc)
                let beziers = segment.beziers
                #expect(beziers.count == 2)
                #expect(near(try #require(segment.start), at(4, 2)))
                #expect(near(try #require(beziers.first).start, try #require(segment.start)))
                #expect(near(try #require(beziers.last).end, try #require(segment.end)))
            }

            @Test
            func `The identity returns lines and curves unchanged, and maps compose`() {
                let curve = Geo.Bezier.cubic(from: at(1, 0), control1: at(2, 2), control2: at(3, -1), to: at(4, 0))
                let path = Geo.Path(subpaths: [.init(start: at(0, 0), segments: [line(0, 0, 1, 0), .bezier(curve)], isClosed: true)])
                #expect(path.transformed(by: .identity) == path)
                let first = Map(rows: [[2, 1, 3], [0, 4, -1]])
                let second = Map(rows: [[0, -1, 5], [1, 2, 8]])
                #expect(path.transformed(by: first).transformed(by: second) == path.transformed(by: second.multiplied(by: first)))
            }
        }
    }

    extension `Geometry.Path Tests` {
        @Suite
        struct `Flattening replaces curves by lines within a tolerance` {
            @Test
            func `Lines stay as they are`() throws {
                let path = Geo.Path(subpaths: [square(0, 4), .init(start: at(1, 1), segments: [line(1, 1, 2, 5)], isClosed: false)])
                #expect(try path.flattened(tolerance: 0.5) == path)
            }

            @Test
            func `A curve becomes lines whose vertices lie on it and that stay within the tolerance`() throws {
                let curve = Geo.Bezier.quadratic(from: at(-1, 1), control: at(0, -1), to: at(1, 1))
                let path = Geo.Path(subpaths: [.init(start: at(-1, 1), segments: [.bezier(curve)], isClosed: true)])
                let flat = try path.flattened(tolerance: 0.001)
                let segments = flat.subpaths[0].segments
                #expect(flat.subpaths.count == 1)
                #expect(flat.subpaths[0].isClosed)
                #expect(flat.subpaths[0].start == at(-1, 1))
                #expect(segments.count >= 16)
                var previous = at(-1, 1)
                for segment in segments {
                    guard case .line(let piece) = segment else {
                        Issue.record("flattening left a curve")
                        continue
                    }
                    #expect(piece.start == previous)
                    #expect(abs(piece.end[1] - piece.end[0] * piece.end[0]) < 1e-12)
                    #expect(piece.end[0] > piece.start[0])
                    let width = piece.end[0] - piece.start[0]
                    #expect(width * width / 4 <= 0.001)
                    previous = piece.end
                }
                #expect(previous == at(1, 1))
            }

            @Test
            func `A looser tolerance gives fewer lines, down to the chord`() throws {
                let curve = Geo.Bezier.quadratic(from: at(-1, 1), control: at(0, -1), to: at(1, 1))
                let path = Geo.Path(subpaths: [.init(start: at(-1, 1), segments: [.bezier(curve)], isClosed: false)])
                let fine = try path.flattened(tolerance: 0.0001).segmentCount
                let coarse = try path.flattened(tolerance: 0.01).segmentCount
                #expect(fine > coarse)
                #expect(coarse > 1)
                #expect(try path.flattened(tolerance: 2).subpaths[0].segments == [line(-1, 1, 1, 1)])
            }

            @Test
            func `A control point beyond the chord's ends is not mistaken for flat`() throws {
                let curve = Geo.Bezier.cubic(from: at(0, 0), control1: at(8, 0), control2: at(-4, 0), to: at(1, 0))
                let path = Geo.Path(subpaths: [.init(start: at(0, 0), segments: [.bezier(curve)], isClosed: false)])
                let flat = try path.flattened(tolerance: 0.01)
                #expect(flat.segmentCount > 2)
                var reach = 0.0
                for segment in flat.subpaths[0].segments {
                    if case .line(let piece) = segment { reach = max(reach, piece.end[0]) }
                }
                #expect(reach > 2)
                #expect(flat.subpaths[0].end == at(1, 0))
            }

            @Test
            func `An arc becomes chords with vertices on it and a sagitta within the tolerance`() throws {
                let path = Geo.Path(subpaths: [try #require(circle(radius: 10))])
                let flat = try path.flattened(tolerance: 0.01)
                let segments = flat.subpaths[0].segments
                #expect(flat.subpaths[0].isClosed)
                #expect(segments.count > 4)
                for segment in segments {
                    guard case .line(let piece) = segment else {
                        Issue.record("flattening left a curve")
                        continue
                    }
                    #expect(abs((piece.end[0] * piece.end[0] + piece.end[1] * piece.end[1]).squareRoot() - 10) < 1e-9)
                    let middle = (x: (piece.start[0] + piece.end[0]) / 2, y: (piece.start[1] + piece.end[1]) / 2)
                    #expect((middle.x * middle.x + middle.y * middle.y).squareRoot() >= 10 - 0.01)
                }
                #expect(near(try #require(flat.subpaths[0].end), at(10, 0)))
            }

            @Test
            func `No chord spans more than a quarter turn however loose the tolerance`() throws {
                let path = Geo.Path(subpaths: [try #require(circle(radius: 1))])
                #expect(try path.flattened(tolerance: 100).segmentCount == 4)
                #expect(try path.flattened(tolerance: 0.9).segmentCount == 4)
            }

            @Test
            func `An elliptical arc is flattened by its longer radius`() throws {
                let arc = try #require(Geo.Ellipse.Arc(center: at(0, 0), semiaxes: .init(major: 10, minor: 1), orientation: .zero, start: .zero, end: .pi.half))
                let path = Geo.Path(subpaths: [.init(start: at(10, 0), segments: [.ellipticalArc(arc)], isClosed: false)])
                let flat = try path.flattened(tolerance: 0.01)
                for segment in flat.subpaths[0].segments {
                    guard case .line(let piece) = segment else { continue }
                    let middle = (x: (piece.start[0] + piece.end[0]) / 2 / 10, y: (piece.start[1] + piece.end[1]) / 2)
                    #expect(abs(piece.end[0] * piece.end[0] / 100 + piece.end[1] * piece.end[1] - 1) < 1e-9)
                    #expect((middle.x * middle.x + middle.y * middle.y).squareRoot() >= 1 - 0.001)
                }
                #expect(near(try #require(flat.subpaths[0].end), at(0, 1)))
            }

            @Test
            func `A gap longer than the tolerance gets a joining line, a shorter one is closed up`() throws {
                let path = Geo.Path(subpaths: [.init(start: at(0, 0), segments: [line(0, 0, 1, 0), line(1, 3, 2, 3)], isClosed: false)])
                #expect(try path.flattened(tolerance: 0.5).subpaths[0].segments == [line(0, 0, 1, 0), line(1, 0, 1, 3), line(1, 3, 2, 3)])
                #expect(try path.flattened(tolerance: 5).subpaths[0].segments == [line(0, 0, 1, 0), line(1, 0, 2, 3)])
                let late = Geo.Path(subpaths: [.init(start: at(0, 0), segments: [line(4, 0, 5, 0)], isClosed: false)])
                #expect(try late.flattened(tolerance: 0.5).subpaths[0].segments == [line(0, 0, 4, 0), line(4, 0, 5, 0)])
            }

            @Test
            func `Segments that convert to no Bézier curve add nothing`() throws {
                let still = try #require(Geo.Arc(center: at(5, 5), radius: 1, start: Angle.Radian.Value(_unchecked: 1), end: Angle.Radian.Value(_unchecked: 1)))
                let lone = try Geo.Bezier(controlPoints: [at(7, 7)])
                let path = Geo.Path(subpaths: [.init(start: at(0, 0), segments: [.arc(still), .bezier(lone), line(0, 0, 1, 0)], isClosed: false)])
                #expect(try path.flattened(tolerance: 0.1).subpaths[0].segments == [line(0, 0, 1, 0)])
            }

            @Test
            func `A curve that starts away from the point before it is reached by a line`() throws {
                func turn(_ angle: Double) -> Angle.Radian.Value<Double> { .init(_unchecked: angle) }
                let quarter = try #require(Geo.Arc(center: at(5, 0), radius: 1, start: .zero, end: turn(1.5)))
                let still = try #require(
                    Geo.Ellipse.Arc(center: at(0, 0), semiaxes: .init(major: 3, minor: 1), orientation: .zero, start: turn(1), end: turn(1))
                )
                let curve = Geo.Bezier.cubic(from: at(6, 0), control1: at(6, 1), control2: at(7, 2), to: at(8, 2))
                for segment in [Geo.Path.Segment.arc(quarter), .bezier(curve)] {
                    let path = Geo.Path(subpaths: [.init(start: at(0, 0), segments: [.ellipticalArc(still), segment], isClosed: false)])
                    let lines = try path.flattened(tolerance: 0.01).subpaths[0].segments
                    #expect(lines.count > 2 && lines.first == line(0, 0, 6, 0))
                }
            }

            @Test(arguments: [0, -1, Double.nan, Double.infinity])
            func `A tolerance that is not positive and finite is refused`(tolerance: Double) throws {
                let path = Geo.Path(subpaths: [try #require(circle(radius: 1))])
                #expect(throws: Geo.Path.Error.tolerance) { try path.flattened(tolerance: .quantized(tolerance)) }
            }
        }
    }

    extension `Geometry.Path Tests` {
        @Suite
        struct `The winding number counts counterclockwise turns around a point` {
            @Test
            func `A counterclockwise square winds once, a clockwise one minus once, and outside is zero`() {
                let forward = Geo.Path(subpaths: [square(0, 4)])
                let backward = Geo.Path(subpaths: [square(0, 4, clockwise: true)])
                #expect(forward.winding(around: at(2, 2)) == 1)
                #expect(backward.winding(around: at(2, 2)) == -1)
                for outside in [at(-1, 2), at(5, 2), at(2, -1), at(2, 5), at(5, 5)] {
                    #expect(forward.winding(around: outside) == 0)
                    #expect(backward.winding(around: outside) == 0)
                }
            }

            @Test
            func `Subpaths add, so the two rules part where the count is even`() {
                let nested = Geo.Path(subpaths: [square(0, 6), square(2, 4)])
                let holed = Geo.Path(subpaths: [square(0, 6), square(2, 4, clockwise: true)])
                #expect(nested.winding(around: at(3, 3)) == 2)
                #expect(nested.contains(at(3, 3), rule: .nonzero))
                #expect(!nested.contains(at(3, 3), rule: .evenodd))
                #expect(nested.contains(at(1, 1), rule: .evenodd))
                #expect(holed.winding(around: at(3, 3)) == 0)
                #expect(!holed.contains(at(3, 3), rule: .nonzero))
                #expect(!holed.contains(at(3, 3), rule: .evenodd))
                #expect(holed.contains(at(1, 1), rule: .nonzero))
            }

            @Test
            func `A pentagram winds twice around its centre and once around its points`() {
                let star = Geo.Path(subpaths: [polygon([(0, 10), (-5.878, -8.09), (9.511, 3.09), (-9.511, 3.09), (5.878, -8.09)])])
                #expect(star.winding(around: at(0, 0)) == 2)
                #expect(star.winding(around: at(0, 8)) == 1)
                #expect(star.contains(at(0, 0), rule: .nonzero))
                #expect(!star.contains(at(0, 0), rule: .evenodd))
                #expect(star.contains(at(0, 8), rule: .evenodd))
            }

            @Test
            func `An open subpath counts as closed by a straight line`() {
                let open = Geo.Path(subpaths: [.init(start: at(0, 0), segments: [line(0, 0, 4, 0), line(4, 0, 0, 4)], isClosed: false)])
                #expect(open.winding(around: at(1, 1)) == 1)
                #expect(open.winding(around: at(3, 3)) == 0)
            }

            @Test
            func `A gap between segments counts as a straight line`() {
                let gapped = Geo.Path(subpaths: [.init(start: at(0, 0), segments: [line(0, 0, 4, 0), line(4, 4, 0, 4)], isClosed: true)])
                #expect(gapped.winding(around: at(2, 2)) == 1)
                #expect(gapped.winding(around: at(3.999, 2)) == 1)
                #expect(gapped.winding(around: at(4.001, 2)) == 0)
                let late = Geo.Path(subpaths: [.init(start: at(0, 0), segments: [line(0, 4, 4, 4), line(4, 4, 4, 0)], isClosed: true)])
                #expect(late.winding(around: at(2, 2)) == -1)
                #expect(late.winding(around: at(-0.001, 2)) == 0)
            }

            @Test(arguments: [0.0, 0.3, 0.7853981633974483, 1.2, 2.5, 3.9, 5.5])
            func `A circular arc is followed exactly, not through a Bézier or a chord`(direction: Double) throws {
                let path = Geo.Path(subpaths: [try #require(circle(radius: 1))])
                let inside = at(0.999999 * Double.cos(direction), 0.999999 * Double.sin(direction))
                let outside = at(1.000001 * Double.cos(direction), 1.000001 * Double.sin(direction))
                #expect(path.winding(around: inside) == 1)
                #expect(path.winding(around: outside) == 0)
            }

            @Test(arguments: [-0.5, 0.9, 2.0, 4.1])
            func `An arc is followed exactly wherever it starts`(start: Double) throws {
                let arc = try #require(Geo.Arc(center: at(0, 0), radius: 1, start: Angle.Radian.Value(_unchecked: start), end: Angle.Radian.Value(_unchecked: start + 2 * Double.pi)))
                let path = Geo.Path(subpaths: [.init(start: arc.point(at: 0), segments: [.arc(arc)], isClosed: true)])
                for unit in [(1.0, 0.0), (0, 1), (-1, 0), (0, -1)] {
                    #expect(path.winding(around: at(0.999 * unit.0, 0.999 * unit.1)) == 1)
                    #expect(path.winding(around: at(1.001 * unit.0, 1.001 * unit.1)) == 0)
                }
            }

            @Test
            func `A curve that is one point winds around nothing, even that point`() {
                let still = Geo.Bezier.cubic(from: at(1, 1), control1: at(1, 1), control2: at(1, 1), to: at(1, 1))
                let path = Geo.Path(subpaths: [.init(start: at(1, 1), segments: [.bezier(still)], isClosed: true)])
                #expect(path.winding(around: at(1, 1)) == 0)
                #expect(path.winding(around: at(0, 0)) == 0)
            }

            @Test
            func `An arc counts every turn it makes, with its sign`() throws {
                #expect(Geo.Path(subpaths: [try #require(circle(radius: 1, turns: 2))]).winding(around: at(0.2, 0.3)) == 2)
                #expect(Geo.Path(subpaths: [try #require(circle(radius: 1, turns: -1))]).winding(around: at(0.2, 0.3)) == -1)
                #expect(Geo.Path(subpaths: [try #require(circle(radius: 1, turns: 2))]).winding(around: at(1.2, 0.3)) == 0)
                #expect(!Geo.Path(subpaths: [try #require(circle(radius: 1, turns: 2))]).contains(at(0.2, 0.3), rule: .evenodd))
            }

            @Test
            func `A half disc is bounded by its arc and its closing line`() throws {
                let arc = try #require(Geo.Arc(center: at(0, 0), radius: 1, start: .zero, end: .pi.full))
                let path = Geo.Path(subpaths: [.init(start: at(1, 0), segments: [.arc(arc)], isClosed: true)])
                #expect(path.winding(around: at(0, 0.5)) == 1)
                #expect(path.winding(around: at(0.7, 0.7)) == 1)
                #expect(path.winding(around: at(0.71, 0.71)) == 0)
                #expect(path.winding(around: at(0, -0.001)) == 0)
            }

            @Test
            func `A rotated elliptical arc is followed exactly`() throws {
                let turn = 0.5
                let arc = try #require(Geo.Ellipse.Arc(center: at(3, 4), semiaxes: .init(major: 2, minor: 1), orientation: Angle.Radian.Value(_unchecked: turn), start: .zero, end: .pi.two))
                let path = Geo.Path(subpaths: [.init(start: arc.point(at: 0), segments: [.ellipticalArc(arc)], isClosed: true)])
                let major = (x: Double.cos(turn), y: Double.sin(turn))
                let minor = (x: -Double.sin(turn), y: Double.cos(turn))
                #expect(path.winding(around: at(3 + 1.99999 * major.x, 4 + 1.99999 * major.y)) == 1)
                #expect(path.winding(around: at(3 + 2.00001 * major.x, 4 + 2.00001 * major.y)) == 0)
                #expect(path.winding(around: at(3 - 0.99999 * minor.x, 4 - 0.99999 * minor.y)) == 1)
                #expect(path.winding(around: at(3 - 1.00001 * minor.x, 4 - 1.00001 * minor.y)) == 0)
            }

            @Test(arguments: [-0.9, -0.5, -0.001, 0.25, 0.75])
            func `A Bézier curve is followed exactly`(x: Double) {
                let curve = Geo.Bezier.quadratic(from: at(-1, 1), control: at(0, -1), to: at(1, 1))
                let path = Geo.Path(subpaths: [.init(start: at(-1, 1), segments: [.bezier(curve)], isClosed: true)])
                #expect(path.winding(around: at(x, x * x + 1e-9)) == 1)
                #expect(path.winding(around: at(x, x * x - 1e-9)) == 0)
                #expect(path.winding(around: at(x, 1 + 1e-9)) == 0)
            }

            @Test
            func `A cubic with a loop winds around the loop`() {
                let curve = Geo.Bezier.cubic(from: at(0, 0), control1: at(4, 3), control2: at(-3, 3), to: at(1, 0))
                let path = Geo.Path(subpaths: [.init(start: at(0, 0), segments: [.bezier(curve)], isClosed: true)])
                let flat = Geo.Path(subpaths: [polygon([(0, 0), (4, 3), (-3, 3), (1, 0)])])
                #expect(path.winding(around: at(0.5, 0.2)) == -1)
                #expect(path.winding(around: at(0.5, 1.6)) == 1)
                #expect(flat.winding(around: at(0.5, 2.5)) == 1)
                #expect(path.winding(around: at(0.5, 2.5)) == 0)
            }

            @Test(arguments: maps)
            func `Moving path and point together keeps the number, and a reflection negates it`(map: Matrix<2, 3, Double>) throws {
                let curve = Geo.Bezier.cubic(from: at(4, 0), control1: at(4, 3), control2: at(1, 4), to: at(0, 4))
                let arc = try #require(Geo.Arc(center: at(0, 0), radius: 4, start: .pi.half, end: Angle.Radian.Value(_unchecked: 1.5 * Double.pi)))
                let path = Geo.Path(subpaths: [.init(start: at(4, 0), segments: [.bezier(curve), .arc(arc), line(0, -4, 4, 0)], isClosed: true), square(-1, 1)])
                let sign = map.linear.determinant < 0 ? -1 : 1
                let moved = path.transformed(by: map)
                for point in [at(0, 0), at(2, 2), at(-3, 0.5), at(3.2, 3.2), at(-5, 0), at(1.5, -1.5), at(3, -2)] {
                    #expect(moved.winding(around: point.transformed(by: map)).turns == sign * path.winding(around: point).turns)
                }
                #expect(path.winding(around: at(0, 0)) == 2)
                #expect(path.winding(around: at(3.2, 3.2)) == 0)
            }

            @Test
            func `Nothing winds around a point that is not finite, and an empty path winds around nothing`() throws {
                let path = Geo.Path(subpaths: [square(0, 4), try #require(circle(radius: 3))])
                #expect(path.winding(around: at(.nan, 1)) == 0)
                #expect(path.winding(around: at(1, .infinity)) == 0)
                #expect(Geo.Path(subpaths: []).winding(around: at(0, 0)) == 0)
                #expect(Geo.Path(subpaths: [.init(start: at(0, 0), segments: [], isClosed: true)]).winding(around: at(0, 0)) == 0)
            }

            @Test
            func `A curve is reached by a straight line, wherever it starts`() throws {
                func turn(_ angle: Double) -> Angle.Radian.Value<Double> { .init(_unchecked: angle) }
                let arc = try #require(Geo.Arc(center: at(10, 0), radius: 1, start: turn(Double.pi / 2), end: turn(Double.pi)))
                let curve = Geo.Bezier.cubic(from: at(10, 1), control1: at(9.5, 1), control2: at(9, 0.5), to: at(9, 0))
                for segment in [Geo.Path.Segment.arc(arc), .bezier(curve)] {
                    let path = Geo.Path(subpaths: [.init(start: at(0, 0), segments: [line(0, 0, 10, -5), segment], isClosed: true)])
                    #expect(path.winding(around: at(9.9, 0)) == 1)
                    #expect(path.winding(around: at(8, 0.5)) == 0)
                }
                let above = try #require(Geo.Arc(center: at(0, 0), radius: 1, start: turn(Double.pi / 4), end: turn(Double.pi * 3 / 4)))
                let fan = Geo.Path(subpaths: [.init(start: at(0, -1), segments: [.arc(above)], isClosed: true)])
                #expect(fan.winding(around: at(0.3, 0.3)) == 1)
                let rise = Geo.Bezier.cubic(from: at(1, 0), control1: at(1.5, 0.2), control2: at(1.5, 0.8), to: at(1, 1))
                let sail = Geo.Path(subpaths: [.init(start: at(0, 0), segments: [.bezier(rise)], isClosed: true)])
                #expect(sail.winding(around: at(0.5, 1e-12)) == 1)
                #expect(sail.winding(around: at(0.5, -1e-12)) == 0)
            }

            @Test
            func `A curve that is one point or has no sweep is no detour`() throws {
                let still = try #require(Geo.Arc(center: at(0, 9), radius: 1, start: .zero, end: .zero))
                let lone = try Geo.Bezier(controlPoints: [at(0, 9)])
                for segment in [Geo.Path.Segment.arc(still), .bezier(lone)] {
                    let path = Geo.Path(subpaths: [.init(start: at(0, 0), segments: [line(0, 0, 4, 0), line(4, 0, 4, 4), segment], isClosed: true)])
                    #expect(path.winding(around: at(3, 1)) == 1)
                    #expect(path.winding(around: at(1, 3)) == 0)
                }
            }

            @Test
            func `A curve with a point that is not finite counts as the line to its end, and an arc of no place as nothing`() throws {
                let curve = Geo.Bezier.cubic(from: at(4, 0), control1: at(.nan, 1), control2: at(9, 9), to: at(4, 4))
                let bent = Geo.Path(subpaths: [.init(start: at(0, 0), segments: [line(0, 0, 4, 0), .bezier(curve), line(4, 4, 0, 4)], isClosed: true)])
                #expect(bent.winding(around: at(2, 2)) == 1)
                #expect(bent.winding(around: at(5, 4.5)) == 0)
                let last = Geo.Path(subpaths: [.init(start: at(0, 0), segments: [line(0, 0, 4, 0), .bezier(curve)], isClosed: true)])
                #expect(last.winding(around: at(3, 1)) == 1)
                for center in [at(.nan, 0), at(0, .nan), at(.infinity, 0), at(.nan, .nan)] {
                    let arc = try #require(Geo.Arc(center: center, radius: 1, start: .zero, end: Angle.Radian.Value(_unchecked: 6)))
                    let path = Geo.Path(subpaths: [.init(start: at(0, 0), segments: [.arc(arc)], isClosed: false)])
                    #expect(path.winding(around: at(0, 0.5)) == 0)
                }
            }

            @Test(arguments: Direction::Direction.Winding.Rule.allCases)
            func `Containment is the rule applied to the winding number`(rule: Direction::Direction.Winding.Rule) throws {
                let path = Geo.Path(subpaths: [square(0, 6), square(2, 4), try #require(circle(radius: 1, turns: -1))])
                for point in [at(3, 3), at(1, 1), at(0.5, 0.5), at(-0.5, -0.5), at(9, 9)] {
                    #expect(path.contains(point, rule: rule) == rule.contains(path.winding(around: point)))
                }
            }
        }
    }

    extension `Geometry.Path Tests` {
        @Suite
        struct `A path trimmed to a share of its length` {
            private func length(_ path: Geo.Path) -> Double {
                path.subpaths.reduce(0) { $0 + $1.length().underlying }
            }

            @Test(arguments: parameters)
            func `Each subpath keeps that share of its own length, from its start`(share: Double) throws {
                let polyline = Geo.Path.Subpath(start: at(0, 0), segments: [line(0, 0, 3, 0), line(3, 0, 3, 4)], isClosed: false)
                let path = Geo.Path(subpaths: [polyline, square(0, 2), try #require(circle(radius: 2))])
                let trimmed = path.trimmed(to: Scale(share))
                #expect(trimmed.subpaths.count == 3)
                for (whole, part) in zip(path.subpaths, trimmed.subpaths) {
                    #expect(part.start == whole.start)
                    #expect(abs(part.length().underlying - share * whole.length().underlying) < 1e-9)
                }
            }

            @Test
            func `Lines and arcs are cut exactly, and the closing line counts as a segment`() throws {
                let polyline = Geo.Path.Subpath(start: at(0, 0), segments: [line(0, 0, 3, 0), line(3, 0, 3, 4)], isClosed: false)
                let half = polyline.prefix(length: 5)
                #expect(half.segments.count == 2 && !half.isClosed)
                #expect(near(try #require(half.end), at(3, 2)))
                let closed = square(0, 2).prefix(length: 7)
                #expect(closed.segments.count == 4 && !closed.isClosed)
                #expect(near(try #require(closed.end), at(0, 1)))
                let quarter = try #require(circle(radius: 2)).prefix(length: .quantized(Double.pi))
                #expect(near(try #require(quarter.end), at(0, 2)))
            }

            @Test
            func `A curve is cut where the length along it reaches the share`() throws {
                let curve = try Geo.Bezier(controlPoints: [at(0, 0), at(1, 3), at(4, 3), at(5, 0)])
                let subpath = Geo.Path.Subpath(start: at(0, 0), segments: [.bezier(curve)], isClosed: false)
                let whole = subpath.length().underlying
                let part = subpath.prefix(length: .quantized(whole * 0.3))
                #expect(abs(part.length().underlying - whole * 0.3) < 1e-9)
                let mirrored = subpath.prefix(length: .quantized(whole * 0.5))
                #expect(near(try #require(mirrored.end), at(2.5, 2.25), within: 1e-3))
                let ellipse = try #require(Geo.Ellipse.Arc(center: at(0, 0), semiaxes: .init(major: 3, minor: 1), orientation: .zero, start: .zero, end: Angle.Radian.Value(_unchecked: Double.pi)))
                let arc = Geo.Path.Subpath(start: at(3, 0), segments: [.ellipticalArc(ellipse)], isClosed: false)
                let top = arc.prefix(length: .quantized(arc.length().underlying / 2))
                #expect(near(try #require(top.end), at(0, 1), within: 1e-3))
            }

            @Test
            func `No length leaves the start point, and the whole length or more the subpath itself`() throws {
                let path = Geo.Path(subpaths: [square(0, 2), try #require(circle(radius: 1))])
                #expect(path.trimmed(to: Scale(1)) == path)
                #expect(path.trimmed(to: Scale(3)) == path)
                let none = path.trimmed(to: Scale(0))
                #expect(none.subpaths.allSatisfy { $0.segments.isEmpty && !$0.isClosed })
                #expect(none.subpaths.map(\.start) == path.subpaths.map(\.start))
                #expect(path.trimmed(to: Scale(-1)) == none)
                #expect(length(path.trimmed(to: Scale(0.5))) > 0)
            }
        }
    }

    extension `Geometry.Path Tests` {
        @Suite
        struct `A lattice of the points a path holds` {
            @Test
            func `The centres of the cells inside, row by row in increasing y`() {
                let path = Geo.Path(subpaths: [square(0, 2)])
                #expect(path.lattice(spacing: 1, rule: .nonzero) == [at(0.5, 0.5), at(1.5, 0.5), at(0.5, 1.5), at(1.5, 1.5)])
                let triangle = Geo.Path(subpaths: [polygon([(0, 0), (4, 0), (0, 4)])])
                #expect(triangle.lattice(spacing: 1, rule: .nonzero).allSatisfy { $0[0] + $0[1] < 4 })
                #expect(triangle.lattice(spacing: 1, rule: .nonzero).count == 6)
            }

            @Test
            func `One corner of one cell is at the origin, whatever the path's place`() {
                let path = Geo.Path(subpaths: [polygon([(-1.2, -0.7), (0.9, -0.7), (0.9, 1.1), (-1.2, 1.1)])])
                let points = path.lattice(spacing: 0.5, rule: .nonzero)
                #expect(
                    points.allSatisfy { point in
                        let column = (point[0] / 0.5 - 0.5)
                        let row = (point[1] / 0.5 - 0.5)
                        return column == column.rounded() && row == row.rounded()
                    }
                )
                #expect(points.first == at(-0.75, -0.25) && points.last == at(0.75, 0.75))
            }

            @Test
            func `A place puts each cell's point where it says, by the cell's column and row`() {
                let path = Geo.Path(subpaths: [square(0, 2)])
                let points = path.lattice(spacing: 1, rule: .nonzero) { column, row in
                    (0.25 + 0.5 * Double(column), 0.125 + 0.25 * Double(row))
                }
                #expect(points == [at(0.25, 0.125), at(1.75, 0.125), at(0.25, 1.375), at(1.75, 1.375)])
            }

            @Test
            func `One row or one column of cells is enough, and cells are counted to two to the power 31`() {
                let row = Geo.Path(subpaths: [polygon([(0, 0.25), (3, 0.25), (3, 0.75), (0, 0.75)])])
                #expect(row.lattice(spacing: 1, rule: .nonzero) == [at(0.5, 0.5), at(1.5, 0.5), at(2.5, 0.5)])
                let column = Geo.Path(subpaths: [polygon([(0.25, 0), (0.75, 0), (0.75, 2), (0.25, 2)])])
                #expect(column.lattice(spacing: 1, rule: .nonzero) == [at(0.5, 0.5), at(0.5, 1.5)])
                let far = 0x1p31
                for (x, y) in [(far - 1, 0), (0, far - 1), (-far + 1, 0), (0, -far + 1)] {
                    let last = Geo.Path(subpaths: [polygon([(x, y), (x + 0.75, y), (x + 0.75, y + 0.75), (x, y + 0.75)])])
                    #expect(last.lattice(spacing: 1, rule: .nonzero) == [at(x + 0.5, y + 0.5)])
                }
                for (x, y) in [(far - 1, 0), (0, far - 1), (-far, 0), (0, -far)] {
                    let past = Geo.Path(subpaths: [polygon([(x, y), (x + 1.75, y), (x + 1.75, y + 1.75), (x, y + 1.75)])])
                    #expect(past.lattice(spacing: 1, rule: .nonzero).isEmpty)
                }
            }

            @Test
            func `The rule decides a hole`() {
                let path = Geo.Path(subpaths: [square(0, 4), square(1, 3)])
                #expect(path.lattice(spacing: 1, rule: .nonzero).count == 16)
                #expect(path.lattice(spacing: 1, rule: .evenodd).count == 12)
            }

            @Test
            func `No spacing, no box, or a box too far gives none`() {
                let path = Geo.Path(subpaths: [square(0, 2)])
                #expect(path.lattice(spacing: 0, rule: .nonzero).isEmpty)
                #expect(path.lattice(spacing: -1, rule: .nonzero).isEmpty)
                #expect(path.lattice(spacing: .infinity, rule: .nonzero).isEmpty)
                #expect(Geo.Path(subpaths: []).lattice(spacing: 1, rule: .nonzero).isEmpty)
                #expect(path.lattice(spacing: 1e-12, rule: .nonzero).isEmpty)
            }
        }
    }
#endif
