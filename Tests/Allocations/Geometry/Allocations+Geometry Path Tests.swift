#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Direction
    import Geometry
    import Matrix
    import Testing

    extension Allocations {
        @Test
        func `Geometry path building counted by hand`() throws {
            typealias G = Geometry<Swift.Double, Swift.Int>
            let origin = G.Point<2>([0, 0])
            let square: [G.Point<2>] = [G.Point<2>([0, 0]), G.Point<2>([4, 0]), G.Point<2>([4, 4]), G.Point<2>([0, 4])]
            let rectangle = G.Rectangle(llx: .quantized(0), lly: .quantized(0), urx: .quantized(10), ury: .quantized(6))
            let radius = G.Radius.quantized(1)
            let circle = try G.Circle(center: origin, radius: 2.0)
            let arc = G.Arc.quadrant(center: origin, radius: radius)!
            let polygon = try G.Polygon(vertices: square)
            let polygons = [polygon]
            let star = try #require(G.Star(points: 5, outer: radius, inner: G.Radius.quantized(0.5), at: origin))
            let subpath = G.Path.Subpath(start: origin, segments: [], isClosed: false)
            let subpaths = [subpath]
            Self.record("Geometry.Path.init(subpaths:)", expected: 0) { Benchmark.consume(G.Path(subpaths: subpaths)) }
            Self.record("Geometry.Path.Subpath.init(start:segments:isClosed:)", expected: 0) {
                Benchmark.consume(G.Path.Subpath(start: origin, segments: [], isClosed: true))
            }
            Self.record("Geometry.Path.polygon(vertices:)", expected: 2) { Benchmark.consume(G.Path.polygon(vertices: square)) }
            Self.record("Geometry.Path.polyline(vertices:)", expected: 2) {
                Benchmark.consume(G.Path.polyline(vertices: square))
            }
            Self.record("Geometry.Path.loop(through:)", expected: 6) { Benchmark.consume(G.Path.loop(through: square)) }
            Self.record("Geometry.Path.init(_:radius:)", expected: 2) { Benchmark.consume(G.Path(rectangle, radius: radius)) }
            Self.record("Geometry.Path.init(_:lowerLeft:lowerRight:upperRight:upperLeft:)", expected: 2) {
                Benchmark.consume(
                    G.Path(rectangle, lowerLeft: radius, lowerRight: radius, upperRight: radius, upperLeft: radius)
                )
            }
            Self.record("Geometry.Path.init(_: Geometry.Circle)", expected: 2) { Benchmark.consume(G.Path(circle)) }
            Self.record("Geometry.Path.init(_: Geometry.Arc)", expected: 2) { Benchmark.consume(G.Path(arc)) }
            Self.record("Geometry.Path.init(_: Geometry.Star)", expected: 4) { Benchmark.consume(G.Path(star)) }
            Self.record("Geometry.Path.init(sector:)", expected: 2) { Benchmark.consume(G.Path(sector: arc)) }
            Self.record("Geometry.Path.init(_:winding:)", expected: 2) {
                Benchmark.consume(G.Path(polygons, winding: .counterclockwise))
            }
        }

        @Test
        func `Geometry path reading counted by hand`() throws {
            typealias G = Geometry<Swift.Double, Swift.Int>
            let origin = G.Point<2>([0, 0])
            let inside = G.Point<2>([3, 2])
            let rectangle = G.Rectangle(llx: .quantized(0), lly: .quantized(0), urx: .quantized(10), ury: .quantized(6))
            let path = G.Path(rectangle, radius: G.Radius.quantized(1))
            let straight = G.Path(rectangle)
            let map = Matrix<2, 3, Swift.Double>(rows: [[2, 0, 1], [0, 2, 1]])
            let tolerance = G.Length.quantized(0.1)
            let stroke = G.Path.Stroke(width: .quantized(1), join: .round, cap: .butt)
            let share = Scale<1, Swift.Double>(0.5)
            Self.record("Geometry.Path.isEmpty", expected: 0) { Benchmark.consume(path.isEmpty) }
            Self.record("Geometry.Path.segmentCount", expected: 0) { Benchmark.consume(path.segmentCount) }
            Self.record("Geometry.Path.beziers", expected: 11) { Benchmark.consume(path.beziers) }
            Self.record("Geometry.Path.boundingBox", expected: 0) { Benchmark.consume(path.boundingBox) }
            Self.record("Geometry.Path.transformed(by:to:)", expected: 2) {
                Benchmark.consume(path.transformed(by: map, to: Swift.Int.self))
            }
            Self.record("Geometry.Path.transformed(by:)", expected: 2) { Benchmark.consume(path.transformed(by: map)) }
            Self.record("Geometry.Path.flattened(tolerance:)", expected: 7) {
                do { Benchmark.consume(try path.flattened(tolerance: tolerance)) } catch {}
            }
            Self.record("Geometry.Path.winding(around:)", expected: 0) { Benchmark.consume(path.winding(around: inside)) }
            Self.record("Geometry.Path.contains(_:rule:)", expected: 0) {
                Benchmark.consume(path.contains(inside, rule: .nonzero))
            }
            Self.record("Geometry.Path.lattice(spacing:rule:place:)", expected: 5) {
                Benchmark.consume(straight.lattice(spacing: 2, rule: .nonzero))
            }
            Self.record("Geometry.Path.stroked(_:tolerance:)", expected: 39) {
                do { Benchmark.consume(try straight.stroked(stroke, tolerance: tolerance)) } catch {}
            }
            Self.record("Geometry.Path.trimmed(to:)", expected: 3) { Benchmark.consume(path.trimmed(to: share)) }
            Self.record("Geometry.Path.Stroke.init(width:join:cap:)", expected: 0) {
                Benchmark.consume(G.Path.Stroke(width: .quantized(2), join: .bevel, cap: .square))
            }
            _ = origin
        }

        @Test
        func `Geometry path shapes counted by hand`() throws {
            typealias G = Geometry<Swift.Double, Swift.Int>
            let origin = G.Point<2>([0, 0])
            let rectangle = G.Rectangle(llx: .quantized(0), lly: .quantized(0), urx: .quantized(10), ury: .quantized(6))
            let shape = G.Superellipse(rectangle, radius: 2, exponent: 4)
            let tolerance = G.Length.quantized(0.5)
            let radial = G.Radial(radius: G.Radius.quantized(3))
            Self.record("Geometry.Path.init(_:tolerance:)", expected: 3) {
                Benchmark.consume(G.Path(shape, tolerance: tolerance))
            }
            Self.record("Geometry.Path.init(_:about:samples:joined:)", expected: 3) {
                Benchmark.consume(G.Path(radial, about: origin, samples: 8, joined: .straight))
            }
        }

        @Test
        func `Geometry path segments counted by hand`() throws {
            typealias G = Geometry<Swift.Double, Swift.Int>
            let origin = G.Point<2>([0, 0])
            let far = G.Point<2>([4, 0])
            let arc = G.Arc.quadrant(center: origin, radius: G.Radius.quantized(2))!
            let segment = G.Path.Segment.arc(arc)
            let line = G.Path.Segment.line(G.LineSegment(start: origin, end: far))
            let map = Matrix<2, 3, Swift.Double>(rows: [[2, 0, 1], [0, 2, 1]])
            let rx = G.Length.quantized(3)
            let subpath = G.Path.Subpath(start: far, segments: [line, segment], isClosed: false)
            let length = G.ArcLength.quantized(2)
            Self.record("Geometry.Path.Segment.start", expected: 0) { Benchmark.consume(segment.start) }
            Self.record("Geometry.Path.Segment.end", expected: 0) { Benchmark.consume(segment.end) }
            Self.record("Geometry.Path.Segment.init(from:to:rx:ry:xAxisOrientation:extent:direction:)", expected: 0) {
                Benchmark.consume(
                    G.Path.Segment(
                        from: origin,
                        to: far,
                        rx: rx,
                        ry: rx,
                        xAxisOrientation: .zero,
                        extent: .minor,
                        direction: .positive
                    )
                )
            }
            Self.record("Geometry.Path.Segment.beziers", expected: 2) { Benchmark.consume(segment.beziers) }
            Self.record("Geometry.Path.Segment.transformed(by:to:)", expected: 0) {
                Benchmark.consume(segment.transformed(by: map, to: Swift.Int.self))
            }
            Self.record("Geometry.Path.Segment.transformed(by:)", expected: 0) {
                Benchmark.consume(segment.transformed(by: map))
            }
            Self.record("Geometry.Path.Subpath.isEmpty", expected: 0) { Benchmark.consume(subpath.isEmpty) }
            Self.record("Geometry.Path.Subpath.end", expected: 0) { Benchmark.consume(subpath.end) }
            Self.record("Geometry.Path.Subpath.length(bezierSegments:)", expected: 0) {
                Benchmark.consume(subpath.length(bezierSegments: 50))
            }
            Self.record("Geometry.Path.Subpath.prefix(length:)", expected: 1) {
                Benchmark.consume(subpath.prefix(length: length))
            }
            Self.record("Geometry.Path.Subpath.transformed(by:to:)", expected: 1) {
                Benchmark.consume(subpath.transformed(by: map, to: Swift.Int.self))
            }
            Self.record("Geometry.Path.Subpath.transformed(by:)", expected: 1) {
                Benchmark.consume(subpath.transformed(by: map))
            }
        }
    }
#endif
