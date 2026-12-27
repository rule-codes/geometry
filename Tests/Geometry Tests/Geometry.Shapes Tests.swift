#if Affine
    @testable import Geometry
    @testable import Affine
    @testable import Linear
    import Matrix
    import Scale
    import Space
    import Testing
    import Vector

    private typealias Geo = Geometry<Double, Void>
    private typealias Single = Geometry<Float, Void>
    private typealias Radians = Angle.Radian.Value<Double>

    private func near(_ a: Double, _ b: Double) -> Bool { abs(a - b) < 1e-9 }

    private func at(_ x: Double, _ y: Double) -> Geo.Point<2> { Geo.Point([x, y]) }

    private let triangle = Geo.Ngon<3>(a: at(0, 0), b: at(3, 0), c: at(0, 4))
    private let square = Geo.Ngon<4>(a: at(0, 0), b: at(2, 0), c: at(2, 2), d: at(0, 2))

    @Suite struct `Geometry.Shapes Tests` {

        @Test func `polygons compare, hash and code by their vertices`() throws {
            var copy = square
            #expect(copy == square && Set([copy, square]).count == 1)
            copy.vertices[0] = at(-1, 0)
            #expect(copy != square && copy.vertices[0] == at(-1, 0))
            let encoder = Text.Encoder()
            try square.encode(to: encoder)
            #expect(try Geo.Ngon<4>(from: Text.Decoder(values: encoder.values)) == square)
        }

        @Test func `the vertices of a quadrilateral and a triangle can be written`() {
            var quad = square
            quad.a = at(9, 1)
            quad.b = at(9, 2)
            quad.c = at(9, 3)
            quad.d = at(9, 4)
            #expect(quad.vertices[0] == at(9, 1) && quad.vertices[1] == at(9, 2))
            #expect(quad.vertices[2] == at(9, 3) && quad.vertices[3] == at(9, 4))
            var three = triangle
            three.a = at(1, 1)
            three.b = at(2, 2)
            three.c = at(3, 3)
            #expect(three.vertices[0] == at(1, 1) && three.vertices[1] == at(2, 2) && three.vertices[2] == at(3, 3))
        }

        @Test func `a polygon has a centroid, a polygon form and scales about it`() throws {
            #expect(square.centroid == at(1, 1))
            #expect(square.polygon?.vertices.count == 4)
            let doubled = try #require(square.scaled(by: 2))
            #expect(doubled.vertices[0] == at(-1, -1) && doubled.vertices[2] == at(3, 3))
            let flat = Geo.Ngon<4>(a: at(0, 0), b: at(1, 0), c: at(2, 0), d: at(3, 0))
            #expect(flat.scaled(by: 2) == nil)
            #expect(!Geo.Ngon<4>(a: at(0, 0), b: at(2, 0), c: at(0.5, 0.5), d: at(0, 2)).isConvex)
            #expect(Geometry<Float, Void>.Ngon<4>(square) { Float($0) }.vertices[2].x.underlying == 2)
        }

        @Test func `a triangle's angles sum to a half turn and its boundary is chosen`() {
            let angles = triangle.angles
            #expect(near(angles.atA.underlying, Double.pi / 2))
            #expect(near(angles.atA.underlying + angles.atB.underlying + angles.atC.underlying, Double.pi))
            let single = Single.Ngon<3>(a: .zero, b: Single.Point([3, 0]), c: Single.Point([0, 4]))
            #expect(abs(single.angles.atA.underlying - Float.pi / 2) < 1e-6)
            #expect(triangle.contains(at(1, 1), boundary: .excluded))
            #expect(!triangle.contains(at(0, 0), boundary: .excluded))
            #expect(!triangle.contains(at(1, 0), boundary: .excluded))
        }

        @Test func `a regular polygon has its stated radius and side`() {
            let byCircumradius = Geo.Ngon<4>.regular(circumradius: 1, at: at(0, 0))
            #expect(near(byCircumradius.vertices[0].x.underlying, 1) && near(byCircumradius.vertices[1].y.underlying, 1))
            let byInradius = Geo.Ngon<4>.regular(inradius: 1, at: at(0, 0))
            #expect(near(byInradius.vertices[0].x.underlying, 2.0.squareRoot()))
            let bySide = Geo.Ngon<4>.regular(sideLength: 2, at: at(0, 0))
            #expect(near(bySide.vertices[0].distance(to: bySide.vertices[1]).underlying, 2))
            let single = Single.Ngon<4>.regular(circumradius: 1, at: .zero)
            #expect(abs(single.vertices[0].x.underlying - 1) < 1e-6)
            let singleInner = Single.Ngon<4>.regular(inradius: 1, at: .zero)
            #expect(abs(singleInner.vertices[0].x.underlying - Float(2).squareRoot()) < 1e-6)
            let singleSide = Single.Ngon<4>.regular(sideLength: 2, at: .zero)
            #expect(abs(singleSide.vertices[0].distance(to: singleSide.vertices[1]).underlying - 2) < 1e-6)
        }

        @Test func `a path of no sweep holds no pieces`() throws {
            let still = try #require(
                Geo.Arc(center: at(0, 0), radius: .init(1), start: Radians(_unchecked: 1), end: Radians(_unchecked: 1))
            )
            let flat = try #require(
                Geo.Ellipse.Arc(
                    center: at(0, 0),
                    semiaxes: .init(major: 2, minor: 1),
                    orientation: Radians(_unchecked: 0),
                    start: Radians(_unchecked: 1),
                    end: Radians(_unchecked: 1)
                )
            )
            let path = Geo.Path(
                subpaths: [.init(start: at(1, 0), segments: [.arc(still), .ellipticalArc(flat)], isClosed: false)]
            )
            #expect(path.beziers == [[]])
        }

        @Test func `subpaths and segments transform, end and report emptiness`() throws {
            let shift = Matrix<2, 3, Double>(rows: [[1, 0, 1], [0, 1, 2]])
            let segment = Geo.Path.Segment.line(.init(start: at(0, 0), end: at(1, 0)))
            #expect(segment.transformed(by: shift).end == at(2, 2))
            let empty = Geo.Path.Subpath(start: at(3, 4), segments: [], isClosed: false)
            #expect(empty.isEmpty && empty.end == at(3, 4))
            let line = Geo.Path.Subpath(start: at(0, 0), segments: [segment], isClosed: false)
            #expect(!line.isEmpty)
            #expect(line.transformed(by: shift).start == at(1, 2))
            let polyline = try #require(Geo.Path.polyline(vertices: [at(0, 0), at(1, 0), at(1, 1)]))
            #expect(polyline.segmentCount == 2)
            #expect(Geo.Path.polyline(vertices: [at(0, 0)]) == nil)
        }

        @Test func `a share along a polyline clamps to its ends`() {
            let points = [at(0, 0), at(2, 0)]
            #expect(Geo.Polyline.point(atShare: 0.5, from: at(0, 0), through: [at(2, 0)]) == at(1, 0))
            #expect(Geo.Polyline.point(atShare: Double.nan, along: points) == at(0, 0))
            #expect(Geo.Polyline.point(atShare: 2, along: points) == at(2, 0))
        }

        @Test func `a region's bounds cover its path and its polygon sample knows its side`() throws {
            let path = try #require(Geo.Path.polygon(vertices: [at(0, 0), at(4, 0), at(4, 3)]))
            let box = try #require(Geo.Region.path(path).boundingBox)
            #expect(box == Geo.Rectangle(llx: 0, lly: 0, urx: 4, ury: 3))
            let sample = Geo.Region.Sample.polygon(1, -1, side: nil) { visit in
                visit(0, 0, 2, 0)
                visit(2, 0, 2, 2)
                visit(2, 2, 0, 2)
                visit(0, 2, 0, 0)
            }
            #expect(sample.distance == 1)
        }

        @Test func `a polygon sample without a stated side counts the turns about the point`() {
            func sample(_ x: Double, _ y: Double, isReversed: Bool) -> Double {
                let corners = [(0.0, 0.0), (6, 0), (6, 4), (0, 4)]
                let ring = isReversed ? corners.reversed() : corners
                return Geo.Region.Sample.polygon(x, y) { visit in
                    for (from, to) in zip(ring, ring.dropFirst() + ring.prefix(1)) { visit(from.0, from.1, to.0, to.1) }
                }
                .distance
            }
            for isReversed in [false, true] {
                #expect(sample(2, 1, isReversed: isReversed) == -1)
                #expect(sample(5, 2, isReversed: isReversed) == -1)
                #expect(sample(-1, 2, isReversed: isReversed) == 1)
                #expect(sample(8, 2, isReversed: isReversed) == 2)
                #expect(sample(3, 7, isReversed: isReversed) == 3)
            }
        }

        @Test func `regions as far apart as the radius of their union keep the nearer one's sample exactly`() {
            var near = Geo.Region.ball(Geo.Circle(center: at(0, 0), radius: 1)).sample(at: at(1, 0))
            var far = Geo.Region.ball(Geo.Circle(center: at(0, 0), radius: 1)).sample(at: at(0, 2))
            (near.distance, far.distance) = (1e-17, 1)
            #expect(near.joined(with: far, radius: 1) == near)
            #expect(far.joined(with: near, radius: 1) == near)
        }

        @Test func `a union of nothing is nowhere, and a radius that is no number rounds nothing`() throws {
            #expect(Geo.Region.union([], radius: 1).distance(to: at(0, 0)) == .infinity)
            let box = Geo.Rectangle(llx: 0, lly: 0, urx: 4, ury: 3)
            let plain = Geo.Region.rectangle(box, radius: 0)
            #expect(Geo.Region.rectangle(box, radius: .nan).distance(to: at(7, 7)) == plain.distance(to: at(7, 7)))
            #expect(plain.boundingBox == box)
            #expect(Geo.Region.union([plain, .union([], radius: 1)], radius: .nan).boundingBox == box)
        }

        @Test func `a superellipse without a proper exponent, radius or tolerance is still an outline`() throws {
            let box = Geo.Rectangle(llx: 0, lly: 0, urx: 4, ury: 2)
            func path(_ radius: Double, _ exponent: Double, _ tolerance: Double) -> Geo.Path {
                Geo.Path(Geo.Superellipse(box, radius: radius, exponent: exponent), tolerance: .quantized(tolerance))
            }
            #expect(path(.nan, 4, 0.1) == path(0, 4, 0.1))
            #expect(path(1, .nan, 0.1) == path(1, 2, 0.1))
            #expect(path(1, 4, 0) == path(1, 4, 0.01))
            #expect(path(1, .infinity, 0.1).subpaths.count == 1)
            let round = Geo.Superellipse(box, radius: 1, exponent: .nan)
            #expect(round.sample(5, 3) == Geo.Superellipse(box, radius: 1, exponent: 2).sample(5, 3))
        }

        @Test func `a superellipse of any size has at most 1024 sides to a corner`() {
            let box = Geo.Rectangle(llx: 0, lly: 0, urx: 1e100, ury: 1e100)
            let path = Geo.Path(Geo.Superellipse(box, radius: 1e99, exponent: 4), tolerance: .quantized(1e-3))
            #expect(path.subpaths[0].segments.count == 4 * 1025)
        }

        @Test func `a superellipse path visits no corner twice`() {
            let square = Geo.Rectangle(llx: -1, lly: -1, urx: 1, ury: 1)
            let round = Geo.Path(Geo.Superellipse(square, radius: 1, exponent: 2), tolerance: .quantized(0.1))
            for case .line(let line) in round.subpaths[0].segments { #expect(line.start != line.end) }
            #expect(round.subpaths[0].segments.last?.end == round.subpaths[0].start)
        }

        @Test func `a superellipse's distance holds where one side of a corner is the smallest number`() {
            let shape = Geo.Superellipse(.init(llx: -4, lly: -1, urx: 4, ury: 1), radius: 1, exponent: 4)
            #expect(shape.sample(13, .leastNonzeroMagnitude).distance == 9)
        }

        @Test func `a superellipse path has the same bits on every platform`() {
            var digest: UInt64 = 0xCBF2_9CE4_8422_2325
            for exponent in [2.5, 3, 4, 5, 7] {
                let shape = Geo.Superellipse(.init(llx: 10, lly: 10, urx: 410, ury: 310), radius: 140, exponent: exponent)
                for case .line(let line) in Geo.Path(shape, tolerance: .quantized(0.001)).subpaths.flatMap(\.segments) {
                    for value in [line.start.x.underlying, line.start.y.underlying] {
                        digest = (digest ^ value.bitPattern) &* 0x100_0000_01B3
                    }
                }
            }
            #expect(digest == 15_818_533_979_711_665_936)
        }

        @Test func `a superellipse rim rises from nothing to the full thickness`() {
            typealias Shape = Geo.Superellipse
            #expect(Shape.height(0, thickness: 2, rim: 1, exponent: 2) == 0)
            #expect(Shape.height(2, thickness: 2, rim: 1, exponent: 2) == 2)
            #expect(near(Shape.height(0.5, thickness: 2, rim: 1, exponent: 2), 3.0.squareRoot()))
            #expect(near(Shape.height(0.5, thickness: 2, rim: 1, exponent: 4), 2 * (1 - 0.0625).squareRoot().squareRoot()))
            #expect(Shape.slope(2, thickness: 2, rim: 1, exponent: 2) == 0)
            #expect(Shape.slope(0, thickness: 2, rim: 1, exponent: 2) == .infinity)
            let steep = 0.5 * 2.5e9.squareRoot() * 2.5e9.squareRoot().squareRoot()
            #expect(abs(Shape.slope(1e-10, thickness: 0.5, rim: 1, exponent: 4) / steep - 1) < 1e-6)
            #expect(near(Shape.slope(0.5, thickness: 2, rim: 1, exponent: 2), 2 / 3.0.squareRoot()))
            #expect(Shape.height(.infinity, thickness: 2, rim: .infinity, exponent: 2) == 2)
            #expect(Shape.slope(1, thickness: .infinity, rim: 1, exponent: 4) == 0)
            let flat = Shape.normal(slope: 0, 1, 0)
            #expect(flat[0] == 0 && flat[2] == 1)
            let upright = Shape.normal(slope: .infinity, 1, 0)
            #expect(upright[0] == 1 && upright[2] == 0)
            #expect(Shape.normal(slope: .infinity, 0, 0)[2] == 1)
        }
    }

    private enum Text {
        final class Values {
            var points: [Geo.Point<2>] = []
        }

        struct Encoder: Swift.Encoder, UnkeyedEncodingContainer {
            let store = Values()
            var values: [Geo.Point<2>] { store.points }
            var codingPath: [any CodingKey] { [] }
            var userInfo: [CodingUserInfoKey: Any] { [:] }
            var count: Int { store.points.count }
            func container<Key: CodingKey>(keyedBy type: Key.Type) -> KeyedEncodingContainer<Key> { fatalError("unused") }
            func unkeyedContainer() -> any UnkeyedEncodingContainer { self }
            func singleValueContainer() -> any SingleValueEncodingContainer { fatalError("unused") }
            mutating func encodeNil() throws {}
            mutating func encode<T: Encodable>(_ value: T) throws {
                guard let point = value as? Geo.Point<2> else { fatalError("unused") }
                store.points.append(point)
            }
            mutating func nestedContainer<Key: CodingKey>(keyedBy type: Key.Type) -> KeyedEncodingContainer<Key> { fatalError("unused") }
            mutating func nestedUnkeyedContainer() -> any UnkeyedEncodingContainer { fatalError("unused") }
            mutating func superEncoder() -> any Swift.Encoder { fatalError("unused") }
        }

        struct Decoder: Swift.Decoder, UnkeyedDecodingContainer {
            var values: [Geo.Point<2>]
            var currentIndex = 0
            var codingPath: [any CodingKey] { [] }
            var userInfo: [CodingUserInfoKey: Any] { [:] }
            var count: Int? { values.count }
            var isAtEnd: Bool { currentIndex >= values.count }
            func container<Key: CodingKey>(keyedBy type: Key.Type) throws -> KeyedDecodingContainer<Key> { fatalError("unused") }
            func unkeyedContainer() throws -> any UnkeyedDecodingContainer { self }
            func singleValueContainer() throws -> any SingleValueDecodingContainer { fatalError("unused") }
            mutating func decodeNil() throws -> Bool { false }
            mutating func decode<T: Decodable>(_ type: T.Type) throws -> T {
                guard !isAtEnd else {
                    throw DecodingError.valueNotFound(type, .init(codingPath: codingPath, debugDescription: "No point is left"))
                }
                defer { currentIndex += 1 }
                guard let point = values[currentIndex] as? T else { fatalError("unused") }
                return point
            }
            mutating func nestedContainer<Key: CodingKey>(keyedBy type: Key.Type) throws -> KeyedDecodingContainer<Key> { fatalError("unused") }
            mutating func nestedUnkeyedContainer() throws -> any UnkeyedDecodingContainer { fatalError("unused") }
            mutating func superDecoder() throws -> any Swift.Decoder { fatalError("unused") }
        }
    }

    extension `Geometry.Shapes Tests` {

        @Test func `a polygon of no vertices has no sides, no area and no bounds`() throws {
            let none = Geo.Ngon<0>([])
            #expect(none.edges == Geo.Edges<0>([]))
            #expect(none.boundingBox == nil)
            #expect(none.area.underlying == 0 && none.perimeter.underlying == 0)
            #expect(none.isConvex && !none.contains(at(0, 0)))
            #expect(none.reversed == none && none.vertexArray.isEmpty)
            #expect(Geometry<Float, Void>.Ngon<0>(none) { Float($0) } == Geometry<Float, Void>.Ngon<0>([]))
            #expect(try Geo.Ngon<0>(from: Text.Decoder(values: [])) == none)
        }

        @Test func `a polygon of one vertex has one side, from the vertex to itself`() {
            let one = Geo.Ngon<1>([at(2, 3)])
            #expect(one.edges.segments[0] == Geo.LineSegment(start: at(2, 3), end: at(2, 3)))
            #expect(one.perimeter.underlying == 0 && one.isConvex)
            #expect(one.boundingBox == Geo.Rectangle(llx: 2, lly: 3, urx: 2, ury: 3))
        }

        @Test func `the sides of a polygon run from each vertex to the next and close`() throws {
            let corners = [at(0, 0), at(4, 1), at(5, 5), at(2, 7), at(-1, 3)]
            let five = try #require(Geo.Ngon<5>(vertices: corners))
            let edges = five.edges
            for i in edges.segments.indices {
                #expect(edges.segments[i] == Geo.LineSegment(start: corners[i], end: corners[(i + 1) % 5]))
            }
            #expect(five.reversed.vertexArray == Array(corners.reversed()))
            #expect(five.shoelace.underlying == 53 && five.reversed.shoelace.underlying == -53)
            #expect(five.boundingBox == Geo.Rectangle(llx: -1, lly: 0, urx: 5, ury: 7))
            #expect(five.contains(at(2, 3)) && !five.contains(at(5, 1)))
            #expect(five.isConvex && five.reversed.isConvex)
        }

        @Test func `a polygon is dented where one turn goes the other way, the first and last included`() {
            let corners = [at(0, 0), at(4, 0), at(1, 1), at(0, 4)]
            for start in corners.indices {
                let turned = Geo.Ngon<4>(vertices: Array(corners[start...] + corners[..<start]))
                #expect(turned?.isConvex == false)
                #expect(turned?.reversed.isConvex == false)
            }
        }

        @Test func `a polygon is read from exactly as many vertices as it has`() throws {
            let encoder = Text.Encoder()
            try square.encode(to: encoder)
            #expect(throws: (any Swift.Error).self) { try Geo.Ngon<5>(from: Text.Decoder(values: encoder.values)) }
            #expect(throws: (any Swift.Error).self) { try Geo.Ngon<3>(from: Text.Decoder(values: encoder.values)) }
        }
    }

    extension `Geometry.Shapes Tests` {

        @Test func `a triangle with its corners on one line has no circle, no inside and no shares`() {
            let flat = Geo.Ngon<3>(a: at(0, 0), b: at(1, 1), c: at(3, 3))
            #expect(flat.circumcircle == nil && flat.orthocenter == nil)
            #expect(flat.barycentric(at(1, 1)) == nil)
            #expect(!flat.contains(at(1, 1), boundary: .included))
        }

        @Test func `two vertices make no polygon`() {
            #expect(Geo.Ngon<2>([at(0, 0), at(1, 0)]).polygon == nil)
        }

        @Test func `rectangles that lie apart have no part in common`() {
            let one = Geo.Rectangle(llx: 0, lly: 0, urx: 1, ury: 1)
            #expect(one.intersection(Geo.Rectangle(llx: 2, lly: 0, urx: 3, ury: 1)) == nil)
            #expect(one.intersection(Geo.Rectangle(llx: 0, lly: 2, urx: 1, ury: 3)) == nil)
        }
    }

    extension `Geometry.Shapes Tests` {

        @Test func `a polygon whose area is at most the smallest step from one has no centre`() {
            let thin = Double.ulpOfOne / 2
            #expect(Geo.Ngon<4>(a: at(0, 0), b: at(1, 0), c: at(1, thin), d: at(0, thin)).centroid == nil)
            #expect(Geo.Ngon<4>(a: at(0, 0), b: at(1, 0), c: at(1, 2 * thin), d: at(0, 2 * thin)).centroid != nil)
            let leg = Double.ulpOfOne.squareRoot()
            #expect(Geo.Ngon<3>(a: at(0, 0), b: at(1, 0), c: at(0, leg)).barycentric(at(0, 0)) == nil)
            #expect(Geo.Ngon<3>(a: at(0, 0), b: at(1, 0), c: at(0, 2 * leg)).barycentric(at(0, 0)) != nil)
        }

        @Test func `an isosceles triangle lies flat where its base is as long as both legs`() {
            #expect(Geo.Ngon<3>.isosceles(base: 4, leg: 2) == Geo.Ngon<3>(a: at(0, 0), b: at(4, 0), c: at(2, 0)))
            #expect(Geo.Ngon<3>.isosceles(base: 4.5, leg: 2) == nil)
        }
    }
#endif
