#if Affine
    @testable import Geometry
    @testable import Affine
    @testable import Linear
    import Ordinal
    import Scale
    import Space
    import Testing
    import Vector

    private typealias Geo = Geometry<Double, Void>
    private typealias Length = Linear<Double, Void>.Magnitude
    private typealias Width = Linear<Double, Void>.Width
    private typealias Height = Linear<Double, Void>.Height

    private enum Grid {}

    extension Grid: Quantizable {
        typealias Scalar = Double
        static var quantum: Double { 0.5 }
    }

    private typealias Gridded = Geometry<Double, Grid>

    @Suite struct `Geometry.Quantities Tests` {

        @Test func `a size scales by one factor or one per dimension`() {
            let size = Geo.Size<2>(width: .init(2), height: .init(6))
            let double = Scale<1, Double>(2)
            #expect((size * double).width.underlying == 4)
            #expect((double * size).height.underlying == 12)
            #expect((size / double).height.underlying == 3)
            let each = Scale<2, Double>(x: 3, y: 4)
            #expect((size * each).height.underlying == 24)
            #expect((each * size).width.underlying == 6)
            let quotient = (size / each).width.underlying
            #expect(abs(quotient - 2.0 / 3.0) < 1e-12, "\(quotient)")
        }

        @Test func `heights, widths and lengths divide into a ratio`() {
            #expect((Height(6) / Height(3)).value == 2)
            #expect((Width(6) / Width(2)).value == 3)
            #expect((Length(8) / Length(2)).value == 4)
        }

        @Test func `heights and widths add, subtract and scale`() {
            let two = Scale<1, Double>(2)
            #expect((Height(1) + Height(2)).underlying == 3)
            #expect((Height(5) - Height(2)).underlying == 3)
            #expect((Width(1) + Width(2)).underlying == 3)
            #expect((Width(5) - Width(2)).underlying == 3)
            #expect((Height(2) * two).underlying == 4)
            #expect((two * Height(2)).underlying == 4)
            #expect((Width(2) * two).underlying == 4)
            #expect((two * Width(2)).underlying == 4)
        }

        @Test func `whole-number heights and widths add and subtract`() {
            typealias H = Geometry<Int, Void>.Height
            typealias W = Geometry<Int, Void>.Width
            #expect((H(5) + H(2)).underlying == 7)
            #expect((H(5) - H(2)).underlying == 3)
            #expect((W(5) + W(2)).underlying == 7)
            #expect((W(5) - W(2)).underlying == 3)
        }

        @Test func `in a quantized space the results land on the grid`() {
            typealias H = Gridded.Height
            typealias W = Gridded.Width
            let third = Scale<1, Double>(1.0 / 3.0)
            #expect((H(1) + H(0.3)).underlying == 1.5)
            #expect((H(1) - H(0.3)).underlying == 0.5)
            #expect((W(1) + W(0.3)).underlying == 1.5)
            #expect((W(1) - W(0.3)).underlying == 0.5)
            #expect((H(1) * third).underlying == 0.5)
            #expect((third * H(1)).underlying == 0.5)
            #expect((W(1) * third).underlying == 0.5)
            #expect((third * W(1)).underlying == 0.5)
        }

        @Test func `a one-dimensional size is a length, width or height`() {
            let value = 3.0
            var size = Geo.Size<1>(value)
            #expect(size.length.underlying == 3 && size.width.underlying == 3 && size.height.underlying == 3)
            #expect(size.horizontal.underlying == 6 && size.vertical.underlying == 6)
            size.length = .init(4)
            #expect(size.width.underlying == 4)
            size.width = .init(5)
            #expect(size.height.underlying == 5)
            size.height = .init(6)
            #expect(size.length.underlying == 6)
            let literal: Geo.Size<1> = 7
            let fraction: Geo.Size<1> = 7.5
            #expect(literal.length.underlying == 7 && fraction.length.underlying == 7.5)
        }

        @Test func `the dimensions of a size can be written`() {
            var square = Geo.Size<2>(width: .init(1), height: .init(2))
            square.width = .init(3)
            square.height = .init(4)
            #expect(square.dimensions[0] == 3 && square.dimensions[1] == 4)
            square[Ordinal(1)] = 9
            #expect(square[Ordinal(1)] == 9)
            var cube = Geo.Size<3>(square, depth: 5)
            #expect(cube.depth == 5 && cube.width.underlying == 3)
            cube.width = .init(6)
            cube.height = .init(7)
            cube.depth = 8
            #expect(cube.dimensions[0] == 6 && cube.dimensions[1] == 7 && cube.dimensions[2] == 8)
            let larger = Geo.Size<2>.zip(square, Geo.Size(width: .init(10), height: .init(1))) { max($0, $1) }
            #expect(larger.width.underlying == 10 && larger.height.underlying == 9)
            #expect((-square).width.underlying == -3)
        }

        @Test func `a magnitude orders and reads as a width, height or value`() {
            let small: Geo.Magnitude = 1
            let large: Geo.Magnitude = 2.5
            #expect(small < large)
            #expect(large.width.underlying == 2.5 && large.height.underlying == 2.5 && large.value == 2.5)
            #expect(Geo.Magnitude.zero.value == 0)
        }

        @Test func `a depth strides along its scalar`() throws {
            let zero = Geo.Depth.zero
            let one: Geo.Depth = 1.5
            #expect(zero.value == 0)
            #expect(zero.distance(to: one) == 1.5)
            #expect(zero.advanced(by: 1.5) == one)
            let whole = Geometry<Float, Void>.Depth(one) { Float($0) }
            #expect(whole.value == 1.5)
        }

        @Test func `the coordinates of a point can be written`() {
            var one = Geo.Point<1>(x: 1)
            #expect(one.x.underlying == 1)
            one.x = 4
            #expect(one.coordinates[0] == 4)
            var two = Geo.Point<2>(x: 1, y: 2)
            two.x = 3
            two.y = 4
            #expect(two == Geo.Point(x: 3, y: 4))
            two[Ordinal(0)] = 9
            #expect(two[Ordinal(0)] == 9)
            two.coordinates = [5, 6]
            #expect(two == Geo.Point(x: 5, y: 6))
            #expect(two.translated(x: 1, y: 1) == Geo.Point(x: 6, y: 7))
            var three = Geo.Point<3>(x: 1, y: 2, z: 3)
            #expect(three.x.underlying == 1 && three.y.underlying == 2 && three.z.underlying == 3)
            three.x = 4
            three.y = 5
            three.z = 6
            #expect(three.coordinates[0] == 4 && three.coordinates[1] == 5 && three.coordinates[2] == 6)
            #expect(Geo.Point<2>(two.position) == two)
        }

        @Test func `edges are named, indexed, compared and hashed`() {
            let a = Geo.Point<2>(x: 0, y: 0)
            let b = Geo.Point<2>(x: 1, y: 0)
            let c = Geo.Point<2>(x: 0, y: 1)
            let segment = Geo.LineSegment(start: a, end: b)
            let other = Geo.LineSegment(start: b, end: c)
            var three = Geo.Edges<3>([segment, other, Geo.LineSegment(start: c, end: a)])
            #expect(three.ab == segment && three.bc == other && three.ca.start == c)
            three.ab = other
            three.bc = segment
            three.ca = segment
            #expect(three.segments[0] == other && three.segments[1] == segment && three.segments[2] == segment)
            #expect(three != Geo.Edges<3>([segment, segment, segment]))
            #expect(three == three)
            #expect(Set([three, three]).count == 1)
            var four = Geo.Edges<4>([segment, segment, segment, segment])
            four.ab = other
            four.bc = other
            four.cd = other
            four.da = other
            #expect(four.ab == other && four.bc == other && four.cd == other && four.da == other)
            four[Ordinal(2)] = segment
            #expect(four[Ordinal(2)] == segment && four.cd == segment)
        }
    }
#endif
