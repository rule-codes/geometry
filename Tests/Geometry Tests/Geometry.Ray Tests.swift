#if Affine
    import Vector
    import Displacement
    import Scale
    import Quantizer
    @testable import Geometry
    import Testing

    @testable import Affine
    @testable import Linear

    private typealias Geo = Geometry<Double, Void>
    private typealias X = Geo.X
    private typealias Y = Geo.Y
    private typealias Dx = Linear<Double, Void>.Dx
    private typealias Dy = Linear<Double, Void>.Dy
    private typealias Distance = Linear<Double, Void>.Magnitude

    private func isApprox(_ a: X, _ b: X, tol: Double = 1e-10) -> Bool {
        let diff = a - b
        let tolerance = Dx.quantized(tol)
        return diff > -tolerance && diff < tolerance
    }

    private func isApprox(_ a: Y, _ b: Y, tol: Double = 1e-10) -> Bool {
        let diff = a - b
        let tolerance = Dy.quantized(tol)
        return diff > -tolerance && diff < tolerance
    }

    private func isApprox(_ a: Distance, _ b: Distance, tol: Double = 1e-10) -> Bool {
        let diff = a - b
        let tolerance = Distance.quantized(tol)
        return diff > -tolerance && diff < tolerance
    }

    enum `Geometry.Ray Tests` {}

    extension `Geometry.Ray Tests` {
        @Suite
        struct `Geometry.Ray - Initialization` {
            @Test
            func `Ray from origin and direction`() throws {
                let ray: Geometry<Double, Void>.Ray = try .init(
                    origin: .init(x: 1, y: 2),
                    direction: .init(dx: 3, dy: 4)
                )
                #expect(ray.origin.x == 1)
                #expect(ray.origin.y == 2)
                #expect(ray.direction.dx == 3)
                #expect(ray.direction.dy == 4)
            }

            @Test
            func `Ray from two points`() throws {
                let ray: Geometry<Double, Void>.Ray = try .init(
                    from: .init(x: 0, y: 0),
                    through: .init(x: 3, y: 4)
                )
                #expect(ray.origin.x == 0)
                #expect(ray.origin.y == 0)
                #expect(ray.direction.dx == 3)
                #expect(ray.direction.dy == 4)
            }

            @Test
            func `Ray in direction`() throws {
                let ray: Geometry<Double, Void>.Ray = try .init(origin: .zero, in: .right)
                #expect(ray.origin.x == 0)
                #expect(ray.origin.y == 0)
                #expect(ray.direction.dx == 1)
                #expect(ray.direction.dy == 0)
            }
        }
    }

    extension `Geometry.Ray Tests` {
        @Suite
        struct `Geometry.Ray - Properties` {
            @Test
            func `Unit direction`() throws {
                let ray: Geometry<Double, Void>.Ray = try .init(
                    origin: .zero,
                    direction: .init(dx: 3, dy: 4)
                )
                let unit = ray.unitDirection
                #expect(unit != nil)
                #expect(abs(unit!.length - 1.0) < 1e-10)
            }

            @Test
            func `A ray with zero direction is refused`() {
                #expect(throws: Geometry<Double, Void>.Line.Error.zeroDirection) {
                    try Geometry<Double, Void>.Ray(origin: .zero, direction: .zero)
                }
            }

            @Test
            func `Conversion to line`() throws {
                let ray: Geometry<Double, Void>.Ray = try .init(
                    origin: .init(x: 5, y: 10),
                    direction: .init(dx: 3, dy: 4)
                )
                let line = ray.line
                #expect(line.point.x == 5)
                #expect(line.point.y == 10)
                #expect(line.direction.dx == 3)
                #expect(line.direction.dy == 4)
            }
        }
    }

    extension `Geometry.Ray Tests` {
        @Suite
        struct `Geometry.Ray - Parametric Points` {
            @Test
            func `Point at parameter 0`() throws {
                let ray: Geometry<Double, Void>.Ray = try .init(
                    origin: .init(x: 5, y: 10),
                    direction: .init(dx: 3, dy: 4)
                )
                let point = ray.point(at: 0)
                #expect(point.x == 5)
                #expect(point.y == 10)
            }

            @Test
            func `Point at parameter 1`() throws {
                let ray: Geometry<Double, Void>.Ray = try .init(
                    origin: .init(x: 5, y: 10),
                    direction: .init(dx: 3, dy: 4)
                )
                let point = ray.point(at: 1)
                #expect(point.x == 8)
                #expect(point.y == 14)
            }

            @Test
            func `Point at parameter 2`() throws {
                let ray: Geometry<Double, Void>.Ray = try .init(
                    origin: .init(x: 0, y: 0),
                    direction: .init(dx: 1, dy: 0)
                )
                let point = ray.point(at: 2)
                #expect(point.x == 2)
                #expect(point.y == 0)
            }
        }
    }

    extension `Geometry.Ray Tests` {
        @Suite
        struct `Geometry.Ray - Containment` {
            @Test
            func `Contains origin`() throws {
                let ray: Geometry<Double, Void>.Ray = try .init(
                    origin: .init(x: 5, y: 5),
                    direction: .init(dx: 1, dy: 0)
                )
                #expect(ray.contains(ray.origin))
            }

            @Test
            func `Contains point along ray`() throws {
                let ray: Geometry<Double, Void>.Ray = try .init(
                    origin: .zero,
                    direction: .init(dx: 1, dy: 1)
                )
                let point: Geometry<Double, Void>.Point<2> = .init(x: 5, y: 5)
                #expect(ray.contains(point))
            }

            @Test
            func `Does not contain point behind origin`() throws {
                let ray: Geometry<Double, Void>.Ray = try .init(
                    origin: .zero,
                    direction: .init(dx: 1, dy: 0)
                )
                let point: Geometry<Double, Void>.Point<2> = .init(x: -5, y: 0)
                #expect(!ray.contains(point))
            }

            @Test
            func `Does not contain point off ray`() throws {
                let ray: Geometry<Double, Void>.Ray = try .init(
                    origin: .zero,
                    direction: .init(dx: 1, dy: 0)
                )
                let point: Geometry<Double, Void>.Point<2> = .init(x: 5, y: 5)
                #expect(!ray.contains(point))
            }
        }
    }

    extension `Geometry.Ray Tests` {
        @Suite
        struct `Geometry.Ray - Line Intersection` {
            @Test
            func `Ray intersects line`() throws {
                let ray: Geometry<Double, Void>.Ray = try .init(
                    origin: .zero,
                    direction: .init(dx: 1, dy: 1)
                )
                let line: Geometry<Double, Void>.Line = try .init(
                    point: .init(x: 0, y: 5),
                    direction: .init(dx: 1, dy: 0)
                )

                let intersection = ray.intersection(with: line)
                #expect(intersection != nil)
                #expect(isApprox(intersection!.x, X(5)))
                #expect(isApprox(intersection!.y, Y(5)))
            }

            @Test
            func `Ray does not intersect line behind origin`() throws {
                let ray: Geometry<Double, Void>.Ray = try .init(
                    origin: .init(x: 0, y: 10),
                    direction: .init(dx: 1, dy: 1)
                )
                let line: Geometry<Double, Void>.Line = try .init(
                    point: .init(x: 0, y: 5),
                    direction: .init(dx: 1, dy: 0)
                )

                let intersection = ray.intersection(with: line)
                #expect(intersection == nil)
            }

            @Test
            func `Ray parallel to line`() throws {
                let ray: Geometry<Double, Void>.Ray = try .init(
                    origin: .zero,
                    direction: .init(dx: 1, dy: 0)
                )
                let line: Geometry<Double, Void>.Line = try .init(
                    point: .init(x: 0, y: 5),
                    direction: .init(dx: 1, dy: 0)
                )

                let intersection = ray.intersection(with: line)
                #expect(intersection == nil)
            }
        }
    }

    extension `Geometry.Ray Tests` {
        @Suite
        struct `Geometry.Ray - Segment Intersection` {
            @Test
            func `Ray intersects segment`() throws {
                let ray: Geometry<Double, Void>.Ray = try .init(
                    origin: .zero,
                    direction: .init(dx: 1, dy: 1)
                )
                let segment: Geometry<Double, Void>.LineSegment = .init(
                    start: .init(x: 0, y: 5),
                    end: .init(x: 10, y: 5)
                )

                let intersection = ray.intersection(with: segment)
                #expect(intersection != nil)
                #expect(isApprox(intersection!.x, X(5)))
                #expect(isApprox(intersection!.y, Y(5)))
            }

            @Test
            func `Ray misses segment`() throws {
                let ray: Geometry<Double, Void>.Ray = try .init(
                    origin: .zero,
                    direction: .init(dx: 1, dy: 1)
                )
                let segment: Geometry<Double, Void>.LineSegment = .init(
                    start: .init(x: 10, y: 5),
                    end: .init(x: 20, y: 5)
                )

                let intersection = ray.intersection(with: segment)
                #expect(intersection == nil)
            }
        }
    }

    extension `Geometry.Ray Tests` {
        @Suite
        struct `Geometry.Ray - Circle Intersection` {
            @Test
            func `Ray through circle center`() throws {
                let ray: Geometry<Double, Void>.Ray = try .init(
                    origin: .zero,
                    direction: .init(dx: 1, dy: 0)
                )
                let circle: Geometry<Double, Void>.Circle = try .init(
                    center: .init(x: 10, y: 0),
                    radius: 5
                )

                let intersections = ray.intersection(with: circle)
                #expect(intersections.count == 2)

                let sorted = intersections.sorted { $0.x < $1.x }
                #expect(isApprox(sorted[0].x, X(5)))
                #expect(isApprox(sorted[1].x, X(15)))
            }

            @Test
            func `Ray tangent to circle`() throws {
                let ray: Geometry<Double, Void>.Ray = try .init(
                    origin: .init(x: 0, y: 5),
                    direction: .init(dx: 1, dy: 0)
                )
                let circle: Geometry<Double, Void>.Circle = try .init(center: .zero, radius: 5)

                let intersections = ray.intersection(with: circle)
                #expect(intersections.count == 1)
                #expect(isApprox(intersections[0].x, X(0)))
                #expect(isApprox(intersections[0].y, Y(5)))
            }

            @Test
            func `Ray misses circle`() throws {
                let ray: Geometry<Double, Void>.Ray = try .init(
                    origin: .init(x: 0, y: 10),
                    direction: .init(dx: 1, dy: 0)
                )
                let circle: Geometry<Double, Void>.Circle = try .init(center: .zero, radius: 5)

                let intersections = ray.intersection(with: circle)
                #expect(intersections.isEmpty)
            }

            @Test
            func `Ray origin inside circle`() throws {
                let ray: Geometry<Double, Void>.Ray = try .init(
                    origin: .zero,
                    direction: .init(dx: 1, dy: 0)
                )
                let circle: Geometry<Double, Void>.Circle = try .init(center: .zero, radius: 5)

                let intersections = ray.intersection(with: circle)
                #expect(intersections.count == 1)
                #expect(isApprox(intersections[0].x, X(5)))
            }
        }
    }
#endif
