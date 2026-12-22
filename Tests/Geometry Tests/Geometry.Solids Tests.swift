#if Affine
    import Displacement
    @testable import Geometry
    @testable import Affine
    @testable import Linear
    import Scale
    import Space
    import Testing
    import Vector

    private typealias Geo = Geometry<Double, Void>
    private typealias Length = Linear<Double, Void>.Magnitude

    private func near(_ a: Double, _ b: Double) -> Bool { abs(a - b) < 1e-9 }

    @Suite struct `Geometry.Solids Tests` {

        @Test func `a square measures what its half side says`() {
            let square = Geo.Square(center: Geo.Point(x: 1, y: 2), side: Length(4))
            #expect(square.halfSide.underlying == 2)
            #expect(square.side.value == 4)
            #expect(near(square.diagonal.value, 4 * 2.0.squareRoot()))
            #expect(square.area.underlying == 16)
            #expect(square.perimeter.underlying == 16)
            #expect(square.width.underlying == 4 && square.height.underlying == 4)
            #expect(square.llx.underlying == -1 && square.urx.underlying == 3)
            #expect(square.lly.underlying == 0 && square.ury.underlying == 4)
            #expect(square.boundingBox == Geo.Rectangle(llx: -1, lly: 0, urx: 3, ury: 4))
        }

        @Test func `a square contains its boundary and nothing beyond`() {
            let square = Geo.Square(halfSide: Length(1))
            #expect(square.center == Geo.Point(x: 0, y: 0))
            #expect(square.contains(Geo.Point(x: 1, y: -1)))
            #expect(!square.contains(Geo.Point(x: 1.5, y: 0)))
            #expect(!square.contains(Geo.Point(x: -1.5, y: 0)))
            #expect(!square.contains(Geo.Point(x: 0, y: 1.5)))
            #expect(!square.contains(Geo.Point(x: 0, y: -1.5)))
        }

        @Test func `the unit square and a square of a side sit at the origin`() {
            #expect(Geo.Square.unit.halfSide.underlying == 1)
            let square = Geo.Square(side: Length(2))
            #expect(square.halfSide.underlying == 1 && square.center == Geo.Point(x: 0, y: 0))
            #expect(Geo.Square(center: Geo.Point(x: 1, y: 1), halfSide: Length(3)).halfSide.underlying == 3)
        }

        @Test func `a square moves, scales and maps`() {
            let square = Geo.Square(halfSide: Length(1))
            let moved = square.translated(by: Geo.Vector(dx: 2, dy: 3), using: Geo.Point<2>.cartesian)
            #expect(moved.center == Geo.Point(x: 2, y: 3) && moved.halfSide == square.halfSide)
            #expect(square.scaled(by: 3).halfSide.underlying == 3)
            let mapped = square.map { Float($0) }
            #expect(mapped.halfSide.underlying == Float(1))
        }

        @Test func `a cube measures its volume, surface and diagonal`() {
            let cube = Geo.Cube(center: Geo.Point(x: 0, y: 0, z: 0), halfSide: Length(1))
            #expect(cube.volume == 8)
            #expect(cube.surfaceArea == 24)
            #expect(near(cube.diagonal.value, 2 * 3.0.squareRoot()))
        }

        @Test func `a cuboid measures itself and its extents can be set`() {
            var box = Geo.Cuboid(halfExtents: Geo.Size(width: .init(1), height: .init(2), depth: 3))
            #expect(box.width.underlying == 2 && box.height.underlying == 4 && box.depth == 6)
            #expect(box.volume == 48)
            #expect(box.surfaceArea == 88)
            #expect(near(box.diagonal.value, 56.0.squareRoot()))
            box.width = .init(10)
            box.height = .init(12)
            box.depth = 14
            #expect(box.halfExtents.dimensions[0] == 5 && box.halfExtents.dimensions[1] == 6 && box.halfExtents.dimensions[2] == 7)
            #expect(box.map { Float($0) }.depth == 14)
        }

        @Test func `moving an edge of a rectangle keeps the opposite edge`() {
            var rectangle = Geo.Rectangle(llx: 0, lly: 0, urx: 4, ury: 2)
            rectangle.llx = 2
            #expect(rectangle.llx.underlying == 2 && rectangle.urx.underlying == 4)
            rectangle.lly = 1
            #expect(rectangle.lly.underlying == 1 && rectangle.ury.underlying == 2)
            rectangle.urx = 8
            #expect(rectangle.llx.underlying == 2 && rectangle.urx.underlying == 8)
            rectangle.ury = 5
            #expect(rectangle.lly.underlying == 1 && rectangle.ury.underlying == 5)
            rectangle.width = .init(2)
            rectangle.height = .init(8)
            #expect(rectangle.halfExtents.width.underlying == 1 && rectangle.halfExtents.height.underlying == 4)
        }

        @Test func `with replaces one edge`() {
            let rectangle = Geo.Rectangle(llx: 0, lly: 0, urx: 4, ury: 2)
            #expect(rectangle.with(llx: 1) == Geo.Rectangle(llx: 1, lly: 0, urx: 4, ury: 2))
            #expect(rectangle.with(lly: 1) == Geo.Rectangle(llx: 0, lly: 1, urx: 4, ury: 2))
            #expect(rectangle.with(urx: 6) == Geo.Rectangle(llx: 0, lly: 0, urx: 6, ury: 2))
            #expect(rectangle.with(ury: 6) == Geo.Rectangle(llx: 0, lly: 0, urx: 4, ury: 6))
        }

        @Test func `a rectangle measures, contains and clamps`() {
            let rectangle = Geo.Rectangle(llx: 0, lly: 0, urx: 3, ury: 4)
            #expect(rectangle.area.underlying == 12)
            #expect(rectangle.perimeter.underlying == 14)
            #expect(rectangle.diagonal.value == 5)
            #expect(!rectangle.isEmpty)
            #expect(Geo.Rectangle(llx: 0, lly: 0, urx: 0, ury: 1).isEmpty)
            #expect(Geo.Rectangle(llx: 0, lly: 0, urx: 1, ury: 0).isEmpty)
            #expect(rectangle.contains(Geo.Rectangle(llx: 1, lly: 1, urx: 2, ury: 2)))
            #expect(!rectangle.contains(Geo.Rectangle(llx: -1, lly: 1, urx: 2, ury: 2)))
            #expect(!rectangle.contains(Geo.Rectangle(llx: 1, lly: -1, urx: 2, ury: 2)))
            #expect(!rectangle.contains(Geo.Rectangle(llx: 1, lly: 1, urx: 5, ury: 2)))
            #expect(!rectangle.contains(Geo.Rectangle(llx: 1, lly: 1, urx: 2, ury: 5)))
            #expect(rectangle.clamped(maxWidth: .init(1)).width.underlying == 1)
            #expect(rectangle.clamped(maxWidth: .init(9)) == rectangle)
            #expect(rectangle.clamped(maxHeight: .init(2)).height.underlying == 2)
            #expect(rectangle.clamped(maxHeight: .init(9)) == rectangle)
        }

        @Test func `a rectangle moves, insets and scales about its centre`() {
            let rectangle = Geo.Rectangle(llx: 0, lly: 0, urx: 10, ury: 10)
            let by = rectangle.translated(dx: .init(1), dy: .init(2), using: Geo.Point<2>.cartesian)
            #expect(by == Geo.Rectangle(llx: 1, lly: 2, urx: 11, ury: 12))
            let moved = rectangle.translated(by: Geo.Vector(dx: -1, dy: -2), using: Geo.Point<2>.cartesian)
            #expect(moved == Geo.Rectangle(llx: -1, lly: -2, urx: 9, ury: 8))
            #expect(rectangle.inset(by: Geo.Size<1>(1)) == Geo.Rectangle(llx: 1, lly: 1, urx: 9, ury: 9))
            let insets = Geo.Insets(top: 1, leading: 2, bottom: 3, trailing: 4)
            #expect(rectangle.inset(by: insets) == Geo.Rectangle(llx: 2, lly: 3, urx: 6, ury: 9))
            #expect(rectangle.scaled(by: 0.5) == Geo.Rectangle(llx: 2.5, lly: 2.5, urx: 7.5, ury: 7.5))
        }

        @Test func `the unit rectangle and one of given half extents sit at the origin`() throws {
            #expect(Geo.Rectangle.unit == Geo.Rectangle(llx: -1, lly: -1, urx: 1, ury: 1))
            let rectangle = Geo.Rectangle(halfExtents: Geo.Size(width: .init(2), height: .init(3)))
            #expect(rectangle == Geo.Rectangle(llx: -2, lly: -3, urx: 2, ury: 3))
            #expect(Geo.Rectangle(try rectangle.validated()) == rectangle)
        }

        @Test func `rectangle area and perimeter are also free functions`() {
            let rectangle = Geo.Rectangle(llx: 0, lly: 0, urx: 2, ury: 3)
            #expect(Geo.area(of: rectangle).underlying == 6)
            #expect(Geo.perimeter(of: rectangle).underlying == 10)
            #expect(Geo.contains(rectangle, Geo.Rectangle(llx: 0, lly: 0, urx: 1, ury: 1)))
            #expect(rectangle.map { Float($0) }.area.underlying == 6)
        }
    }
#endif
