#if Affine
    import Angle
    import Geometry
    import Linear
    import Scale
    import Testing
    import Vector

    private typealias Plane = Geometry<Double, Void>
    private typealias Radians = Angle.Radian.Value<Double>

    @Suite
    struct `Geometry.Measure Tests` {
        private static let units: [Double] = [0x1p-900, 0x1p-500, 0x1p-60, 0x1p-14, 1, 0x1p20, 0x1p500, 0x1p900]

        private static func at(_ x: Double, _ y: Double, in unit: Double) -> Plane.Point<2> {
            Plane.Point<2>([x * unit, y * unit])
        }

        private static func sides(_ corners: [(Double, Double)], in unit: Double) -> [Plane.Point<2>] {
            corners.map { at($0.0, $0.1, in: unit) }
        }

        @Test(arguments: units)
        func `a sound triangle has the same shares in every unit of length`(_ unit: Double) throws {
            let triangle = Plane.Triangle(a: Self.at(1, 1, in: unit), b: Self.at(5, 1, in: unit), c: Self.at(1, 9, in: unit))
            let shares = try #require(triangle.barycentric(Self.at(2, 3, in: unit)))
            #expect(shares == (0.5, 0.25, 0.25))
            #expect(triangle.contains(Self.at(2, 3, in: unit), boundary: .excluded))
            #expect(!triangle.contains(Self.at(4, 8, in: unit), boundary: .included))
        }

        @Test(arguments: units)
        func `a sound polygon has the same centre in every unit of length`(_ unit: Double) throws {
            let corners = Self.sides([(1, 1), (5, 1), (5, 3), (1, 3)], in: unit)
            let centre = Self.at(3, 2, in: unit)
            #expect(try Plane.Polygon(vertices: corners).centroid == centre)
            #expect(Plane.Ngon<4>(a: corners[0], b: corners[1], c: corners[2], d: corners[3]).centroid == centre)
            #expect(Plane.Ngon<4>(a: corners[3], b: corners[2], c: corners[1], d: corners[0]).centroid == centre)
        }

        @Test(arguments: units)
        func `a sound triangle has the same circle around it in every unit of length`(_ unit: Double) throws {
            let triangle = Plane.Triangle(a: Self.at(1, 1, in: unit), b: Self.at(7, 1, in: unit), c: Self.at(1, 9, in: unit))
            let circle = try #require(triangle.circumcircle)
            #expect(circle.center == Self.at(4, 5, in: unit))
            #expect(circle.radius.value == 5 * unit)
            #expect(triangle.orthocenter == Self.at(1, 1, in: unit))
        }

        @Test(arguments: units)
        func `a shape without area is refused in every unit of length`(_ unit: Double) throws {
            let thin = Double.ulpOfOne / 2
            let shapes: [[(Double, Double)]] = [[(0, 0), (1, 1), (3, 3)], [(2, 2), (2, 2), (2, 2)], [(0, 0), (1, 0), (0, thin)]]
            for corners in shapes {
                let points = Self.sides(corners, in: unit)
                let triangle = Plane.Triangle(a: points[0], b: points[1], c: points[2])
                #expect(triangle.barycentric(points[1]) == nil)
                #expect(!triangle.contains(points[1], boundary: .included))
                #expect(triangle.circumcircle == nil)
                #expect(Plane.centroid(of: triangle) == nil)
                #expect(try Plane.Polygon(vertices: points).centroid == nil)
            }
        }

        @Test
        func `a small polygon far from the origin has its centre inside it`() throws {
            let corners = Self.sides([(0x1p30, 0x1p30), (0x1p30 + 0x1p-10, 0x1p30), (0x1p30 + 0x1p-10, 0x1p30 + 0x1p-10), (0x1p30, 0x1p30 + 0x1p-10)], in: 1)
            #expect(try Plane.Polygon(vertices: corners).centroid == Self.at(0x1p30 + 0x1p-11, 0x1p30 + 0x1p-11, in: 1))
        }

        @Test
        func `an answer that is no finite number is none`() throws {
            let triangle = Plane.Triangle(a: Self.at(0, 0, in: 1), b: Self.at(1, 0, in: 1), c: Self.at(0, 1, in: 1))
            #expect(triangle.barycentric(Self.at(.infinity, 0, in: 1)) == nil)
            #expect(triangle.barycentric(Self.at(.nan, 0, in: 1)) == nil)
            for corner in [Self.at(.nan, 0, in: 1), Self.at(3, .nan, in: 1), Self.at(0, -.infinity, in: 1)] {
                let broken = Plane.Triangle(a: Self.at(0, 0, in: 1), b: corner, c: Self.at(0, 1, in: 1))
                #expect(broken.barycentric(Self.at(0, 0, in: 1)) == nil && broken.circumcircle == nil)
                #expect(Plane.centroid(of: broken) == nil)
                #expect(try Plane.Polygon(vertices: [broken.a, corner, broken.c]).centroid == nil)
            }
            let open = Plane.Triangle(a: Self.at(0, 0, in: 1), b: Self.at(.infinity, 0, in: 1), c: Self.at(0, 1, in: 1))
            #expect(open.barycentric(Self.at(0, 0, in: 1)) == nil && open.circumcircle == nil)
            #expect(Plane.centroid(of: open) == nil)
            let most = Double.greatestFiniteMagnitude
            let flat = Plane.Triangle(a: Self.at(most, 0, in: 1), b: Self.at(most, 1, in: 1), c: Self.at(most / 2, 0.5, in: 1))
            #expect(flat.circumcircle == nil)
            #expect(Plane.Ngon<0>([]).centroid == nil)
        }

        @Test
        func `a huge shape whose middle lies past every finite number has none`() throws {
            let slant = 0x1p-20
            for (unit, isFinite) in [(0x1p900, true), (0x1p1015, false)] {
                let flat = Plane.Triangle(a: Self.at(0, 0, in: unit), b: Self.at(1, slant, in: unit), c: Self.at(2, 0, in: unit))
                #expect((flat.circumcircle != nil) == isFinite)
                let crossed = Self.sides([(0, 0), (1, 1), (1, 0), (0, 1 + slant)], in: unit)
                #expect((try Plane.Polygon(vertices: crossed).centroid != nil) == isFinite)
                #expect((Plane.Ngon<4>(a: crossed[0], b: crossed[1], c: crossed[2], d: crossed[3]).centroid != nil) == isFinite)
            }
        }

        @Test(arguments: [0x1p-400, 0x1p-60, 0x1p-14, 1, 0x1p20, 0x1p400])
        func `what lies on a ray, an arc or a side does so in every unit of length`(_ unit: Double) throws {
            let ray = try Plane.Ray(from: Self.at(1, 1, in: unit), through: Self.at(4, 5, in: unit))
            #expect(ray.contains(Self.at(1, 1, in: unit)))
            #expect(ray.contains(Self.at(7, 9, in: unit)))
            #expect(ray.contains(Self.at(7, 9 + 1e-9, in: unit)))
            #expect(!ray.contains(Self.at(7, 9 + 1e-5, in: unit)))

            let arc = try #require(Plane.Arc.quadrant(center: Self.at(0, 0, in: unit), radius: Plane.Radius(2 * unit)))
            #expect(arc.contains(Self.at(2 + 64 * Double.ulpOfOne, 0, in: unit)))
            #expect(!arc.contains(Self.at(2 + 256 * Double.ulpOfOne, 0, in: unit)))

            let square = try Plane.Polygon(vertices: Self.sides([(0, 0), (2, 0), (2, 2), (0, 2)], in: unit))
            #expect(square.isOnBoundary(Self.at(1, 128 * Double.ulpOfOne, in: unit)))
            #expect(!square.isOnBoundary(Self.at(1, 256 * Double.ulpOfOne, in: unit)))
            #expect(!square.isOnBoundary(Self.at(1, 1, in: unit)))
        }

        @Test(arguments: units)
        func `an ellipse is a circle where its axes are alike for their size`(_ unit: Double) throws {
            let step = Double.ulpOfOne
            for (major, minor, isCircle) in [(1.5 + step, 1.5, true), (1 + step, 1, false), (2, 1, false), (0, 0, true)] {
                let ellipse = Plane.Ellipse(center: Self.at(0, 0, in: unit), semiaxes: try .init(major: major * unit, minor: minor * unit))
                #expect((Plane.Circle(ellipse) != nil) == isCircle, "\(major) and \(minor)")
            }
        }

        @Test
        func `a shape of one point has only that point on it`() throws {
            let origin = Self.at(0, 0, in: 1)
            let point = try Plane.Polygon(vertices: [origin, origin, origin])
            #expect(point.isOnBoundary(origin) && !point.isOnBoundary(Self.at(1e-20, 0, in: 1)))
            let arc = try #require(Plane.Arc.quadrant(center: origin, radius: 0))
            #expect(arc.contains(origin) && !arc.contains(Self.at(1e-20, 0, in: 1)))
        }
    }
#endif
