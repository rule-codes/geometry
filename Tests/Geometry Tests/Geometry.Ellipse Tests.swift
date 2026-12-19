#if Affine
    import Vector
    import Displacement
    import Scale
    import Quantizer
    @testable import Geometry
    import Space
    import Testing
    import Direction

    @testable import Affine
    @testable import Linear

    private typealias Geo = Geometry<Double, Void>
    private typealias X = Geo.X
    private typealias Y = Geo.Y
    private typealias Dx = Linear<Double, Void>.Dx
    private typealias Dy = Linear<Double, Void>.Dy
    private typealias Distance = Linear<Double, Void>.Magnitude
    private typealias Width = Linear<Double, Void>.Width
    private typealias Height = Linear<Double, Void>.Height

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

    private func isApprox(_ a: Dx, _ b: Dx, tol: Double = 1e-10) -> Bool {
        let diff = a - b
        let tolerance = Dx.quantized(tol)
        return diff > -tolerance && diff < tolerance
    }

    private func isApprox(_ a: Dy, _ b: Dy, tol: Double = 1e-10) -> Bool {
        let diff = a - b
        let tolerance = Dy.quantized(tol)
        return diff > -tolerance && diff < tolerance
    }

    private func isApprox(_ a: Distance, _ b: Distance, tol: Double = 1e-10) -> Bool {
        let diff = a - b
        let tolerance = Distance.quantized(tol)
        return diff > -tolerance && diff < tolerance
    }

    private func isApproxScalar(_ a: Double, _ b: Double, tol: Double = 1e-10) -> Bool {
        return abs(a - b) < tol
    }

    private func isApprox(_ a: Angle.Radian.Value<Double>, _ b: Angle.Radian.Value<Double>, tol: Double = 1e-10) -> Bool {
        let diff = a - b
        return diff > Angle.Radian.Value(_unchecked: -tol) && diff < Angle.Radian.Value(_unchecked: tol)
    }

    private func ellipse(_ major: Double, _ minor: Double, center: Geo.Point<2> = .zero) throws(Magnitude<Double>.Error) -> Geo.Ellipse {
        Geo.Ellipse(center: center, semiaxes: try .init(major: major, minor: minor))
    }

    enum `Geometry.Ellipse Tests` {}

    extension `Geometry.Ellipse Tests` {
        @Suite
        struct `Geometry.Ellipse - Initialization` {
            @Test
            func `Ellipse initialization`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try #require(
                    .init(
                        center: .init(x: 10, y: 20),
                        semiaxes: .init(major: 8, minor: 5),
                        orientation: .zero
                    )
                )
                #expect(ellipse.center.x == 10)
                #expect(ellipse.center.y == 20)
                #expect(ellipse.semiaxes.major.value == 8)
                #expect(ellipse.semiaxes.minor.value == 5)
                #expect(ellipse.orientation.angle == .zero)
            }

            @Test
            func `Axis-aligned ellipse at origin`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(10, 5)
                #expect(ellipse.center.x == 0)
                #expect(ellipse.center.y == 0)
                #expect(ellipse.orientation.angle == .zero)
            }

            @Test
            func `Circle as special ellipse`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(10, 10, center: .init(x: 5, y: 5))
                #expect(ellipse.semiaxes.major.value == 10)
                #expect(ellipse.semiaxes.minor.value == 10)
            }

            @Test
            func `Ellipse from circle`() throws {
                let circle: Geometry<Double, Void>.Circle = .init(
                    center: .init(x: 5, y: 10),
                    radius: 7
                )
                let ellipse = Geometry<Double, Void>.Ellipse(circle)
                #expect(ellipse.center.x == 5)
                #expect(ellipse.center.y == 10)
                #expect(ellipse.semiaxes.major.value == 7)
                #expect(ellipse.semiaxes.minor.value == 7)
                #expect(ellipse.orientation.angle == .zero)
                #expect(ellipse.isCircle)
            }
        }
    }

    extension `Geometry.Ellipse Tests` {
        @Suite
        struct `Geometry.Ellipse - Properties` {
            @Test
            func `Major and minor axes`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(10, 5)
                #expect(ellipse.axis(.major) == 20)
                #expect(ellipse.axis(.minor) == 10)
            }

            @Test
            func `Eccentricity of circle is zero`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(10, 10)
                #expect(abs(ellipse.eccentricity) < 1e-10)
            }

            @Test
            func `Eccentricity of elongated ellipse`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(5, 3)

                #expect(abs(ellipse.eccentricity - 0.8) < 1e-10)
            }

            @Test
            func `Focal distance`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(5, 3)

                #expect(isApprox(ellipse.focalDistance, Distance(4)))
            }

            @Test
            func `isCircle for circle`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(5, 5)
                #expect(ellipse.isCircle)
            }

            @Test
            func `isCircle for non-circle`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(10, 5)
                #expect(!ellipse.isCircle)
            }
        }
    }

    extension `Geometry.Ellipse Tests` {
        @Suite
        struct `Geometry.Ellipse - Foci` {
            @Test
            func `Foci of axis-aligned ellipse`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(5, 3)
                let foci = ellipse.foci

                #expect(isApprox(foci.f1.x, X(-4)))
                #expect(isApprox(foci.f1.y, Y(0)))
                #expect(isApprox(foci.f2.x, X(4)))
                #expect(isApprox(foci.f2.y, Y(0)))
            }

            @Test
            func `Foci of circle are coincident`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(5, 5)
                let foci = ellipse.foci
                #expect(isApprox(foci.f1.x, X(0)))
                #expect(isApprox(foci.f1.y, Y(0)))
                #expect(isApprox(foci.f2.x, X(0)))
                #expect(isApprox(foci.f2.y, Y(0)))
            }
        }
    }

    extension `Geometry.Ellipse Tests` {
        @Suite
        struct `Geometry.Ellipse - Static Functions` {
            @Test
            func `Geometry.area(of:) ellipse`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(5, 3)
                let area = Geometry.area(of: ellipse)

                #expect(isApproxScalar(area.underlying, 15 * .pi))
            }

            @Test
            func `Geometry.contains(_:point:) center`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = .init(
                    center: .init(x: 5, y: 5),
                    semiaxes: .init(major: 10, minor: 5)
                )
                #expect(Geometry.contains(ellipse, point: ellipse.center))
            }

            @Test
            func `Geometry.contains(_:point:) interior point`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(10, 5)
                let point: Geometry<Double, Void>.Point<2> = .init(x: 5, y: 2)
                #expect(Geometry.contains(ellipse, point: point))
            }

            @Test
            func `Geometry.contains(_:point:) exterior point`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(10, 5)
                let point: Geometry<Double, Void>.Point<2> = .init(x: 15, y: 0)
                #expect(!Geometry.contains(ellipse, point: point))
            }

            @Test
            func `Geometry.point(of:at:) at angle 0`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(10, 5)
                let point = Geometry.point(of: ellipse, at: .zero)
                #expect(isApprox(point.x, X(10)))
                #expect(isApprox(point.y, Y(0)))
            }

            @Test
            func `Geometry.point(of:at:) at angle π/2`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(10, 5)
                let point = Geometry.point(of: ellipse, at: .pi.half)
                #expect(isApprox(point.x, X(0)))
                #expect(isApprox(point.y, Y(5)))
            }

            @Test
            func `Geometry.point(of:at:) at angle π`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(10, 5)
                let point = Geometry.point(of: ellipse, at: .pi.full)
                #expect(isApprox(point.x, X(-10)))
                #expect(isApprox(point.y, Y(0)))
            }
        }
    }

    extension `Geometry.Ellipse Tests` {
        @Suite
        struct `Geometry.Ellipse - Area and Perimeter` {
            @Test
            func `Area property matches static function`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(5, 3)
                #expect(isApproxScalar(ellipse.area.underlying, 15 * .pi))
            }

            @Test
            func `Perimeter approximation for circle`() throws {
                let circle: Geometry<Double, Void>.Ellipse = try ellipse(5, 5)
                #expect(isApprox(circle.perimeter, Distance.quantized(10 * .pi), tol: 0.01))
            }
        }
    }

    extension `Geometry.Ellipse Tests` {
        @Suite
        struct `Geometry.Ellipse - Parametric Points` {
            @Test
            func `Point at parameter 0`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(10, 5)
                let point = ellipse.point(at: .zero)
                #expect(isApprox(point.x, X(10)))
                #expect(isApprox(point.y, Y(0)))
            }

            @Test
            func `Point at parameter π/2`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(10, 5)
                let point = ellipse.point(at: .pi.half)
                #expect(isApprox(point.x, X(0)))
                #expect(isApprox(point.y, Y(5)))
            }

            @Test
            func `Point at parameter π`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(10, 5)
                let point = ellipse.point(at: .pi.full)
                #expect(isApprox(point.x, X(-10)))
                #expect(isApprox(point.y, Y(0)))
            }

            @Test
            func `Tangent at parameter`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(10, 5)
                let tangent = ellipse.tangent(at: .zero)

                #expect(tangent.dy > Dy(0))
            }
        }
    }

    extension `Geometry.Ellipse Tests` {
        @Suite
        struct `Geometry.Ellipse - Containment` {
            @Test
            func `Contains center`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = .init(
                    center: .init(x: 5, y: 5),
                    semiaxes: .init(major: 10, minor: 5)
                )
                #expect(ellipse.contains(ellipse.center))
            }

            @Test
            func `Contains point on boundary`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(10, 5)
                let point: Geometry<Double, Void>.Point<2> = .init(x: 10, y: 0)
                #expect(ellipse.contains(point))
            }

            @Test
            func `Contains interior point`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(10, 5)
                let point: Geometry<Double, Void>.Point<2> = .init(x: 5, y: 2)
                #expect(ellipse.contains(point))
            }

            @Test
            func `Does not contain exterior point`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(10, 5)
                let point: Geometry<Double, Void>.Point<2> = .init(x: 15, y: 0)
                #expect(!ellipse.contains(point))
            }
        }
    }

    extension `Geometry.Ellipse Tests` {
        @Suite
        struct `Geometry.Ellipse - Bounding Box` {
            @Test
            func `Bounding box axis-aligned`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(10, 5)
                let bbox = ellipse.boundingBox
                #expect(isApprox(bbox.llx, X(-10)))
                #expect(isApprox(bbox.lly, Y(-5)))
                #expect(isApprox(bbox.urx, X(10)))
                #expect(isApprox(bbox.ury, Y(5)))
            }

            @Test
            func `Bounding box with center offset`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = .init(
                    center: .init(x: 10, y: 20),
                    semiaxes: .init(major: 5, minor: 3)
                )
                let bbox = ellipse.boundingBox
                #expect(isApprox(bbox.llx, X(5)))
                #expect(isApprox(bbox.lly, Y(17)))
                #expect(isApprox(bbox.urx, X(15)))
                #expect(isApprox(bbox.ury, Y(23)))
            }
        }
    }

    extension `Geometry.Ellipse Tests` {
        @Suite
        struct `Geometry.Ellipse - Circle Conversion` {
            @Test
            func `Circle from circular ellipse`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(5, 5)
                let circle = Geometry<Double, Void>.Circle(ellipse)
                #expect(circle != nil)
                #expect(circle?.radius.value == 5)
            }

            @Test
            func `Circle from non-circular ellipse is nil`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(10, 5)
                let circle = Geometry<Double, Void>.Circle(ellipse)
                #expect(circle == nil)
            }
        }
    }

    extension `Geometry.Ellipse Tests` {
        @Suite
        struct `Geometry.Ellipse - Transformations` {
            @Test
            func `Translation`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(10, 5)
                let translated = ellipse.translated(by: .init(dx: 5, dy: 10), using: Geometry<Double, Void>.Point<2>.cartesian)
                #expect(translated.center.x == X(5))
                #expect(translated.center.y == Y(10))
                #expect(translated.semiaxes.major.value == 10)
                #expect(translated.semiaxes.minor.value == 5)
            }

            @Test
            func `Scaling`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(10, 5)
                let scaled = try #require(ellipse.scaled(by: 2))
                #expect(scaled.semiaxes.major.value == 20)
                #expect(scaled.semiaxes.minor.value == 10)
            }

            @Test
            func `Rotation`() throws {
                let ellipse: Geometry<Double, Void>.Ellipse = try ellipse(10, 5)
                let rotated = try #require(ellipse.rotated(by: .pi.half))
                #expect(isApprox(rotated.orientation.angle, .pi.half))
            }
        }
    }

    extension `Geometry.Ellipse Tests` {
        @Suite
        struct `Geometry.Ellipse.Arc - Bezier segment limit` {
            static let quarter = Double.pi / 2

            static let counts: [(start: Double, end: Double, segments: Int)] = [
                (0, quarter, 1),
                (0, -quarter, 1),
                (0, 4 * quarter, 4),
                (0, -4 * quarter, 4),
                (0, 5 * quarter, 5),
                (0, -5 * quarter, 5),
                (0, quarter * 4095.5, 4096),
                (0, 0, 0),
                (0, quarter * 4096.5, 0),
                (0, 1e12, 0),
                (0, .infinity, 0),
                (0, -.infinity, 0),
                (.infinity, .infinity, 0),
                (-.infinity, 0, 0),
                (0, .nan, 0),
                (-Double.greatestFiniteMagnitude, Double.greatestFiniteMagnitude, 0),
            ]

            @Test
            func `segment demand follows quarter turns up to the 4096 limit and is empty beyond it or when non-finite`() throws {
                for c in Self.counts {
                    let arc = Geometry<Double, Void>.Ellipse.Arc(
                        center: .zero,
                        semiaxes: .init(major: 5, minor: 3),
                        orientation: .zero,
                        start: Angle.Radian.Value(_unchecked: c.start),
                        end: Angle.Radian.Value(_unchecked: c.end)
                    )
                    let count = arc.map { [Geometry<Double, Void>.Bezier](ellipticalArc: $0).count } ?? 0
                    #expect(count == c.segments, "\(c.start) to \(c.end)")
                }
            }
        }
    }

    extension `Geometry.Ellipse Tests` {
        @Suite
        struct `Geometry.Ellipse.Arc - SVG endpoint form` {
            @Test
            func `Semicircle has its center between the endpoints and passes through both`() throws {
                let start: Geo.Point<2> = .init(x: 0, y: 0)
                let end: Geo.Point<2> = .init(x: 10, y: 0)
                let arc = try #require(
                    Geo.Ellipse.Arc(
                        from: start,
                        to: end,
                        rx: 5,
                        ry: 5,
                        xAxisOrientation: .zero,
                        extent: .minor,
                        direction: .positive
                    )
                )
                #expect(isApprox(arc.center.x, X(5)))
                #expect(isApprox(arc.center.y, Y(0)))
                #expect(abs(abs(arc.sweep.underlying) - Double.pi) < 1e-10)
                #expect(arc.sweep.underlying > 0)
                #expect(isApprox(arc.point(at: 0).x, start.x))
                #expect(isApprox(arc.point(at: 0).y, start.y))
                #expect(isApprox(arc.point(at: 1).x, end.x))
                #expect(isApprox(arc.point(at: 1).y, end.y))
            }

            @Test
            func `Major extent picks the longer of the two arcs`() throws {
                let start: Geo.Point<2> = .init(x: 0, y: 0)
                let end: Geo.Point<2> = .init(x: 10, y: 0)
                let small = try #require(
                    Geo.Ellipse.Arc(
                        from: start,
                        to: end,
                        rx: 10,
                        ry: 10,
                        xAxisOrientation: .zero,
                        extent: .minor,
                        direction: .negative
                    )
                )
                let large = try #require(
                    Geo.Ellipse.Arc(
                        from: start,
                        to: end,
                        rx: 10,
                        ry: 10,
                        xAxisOrientation: .zero,
                        extent: .major,
                        direction: .negative
                    )
                )
                #expect(abs(small.sweep.underlying) < Double.pi)
                #expect(abs(large.sweep.underlying) > Double.pi)
                #expect(small.sweep.underlying < 0)
                #expect(large.sweep.underlying < 0)
                #expect(isApprox(large.point(at: 1).x, end.x))
                #expect(isApprox(large.point(at: 1).y, end.y))
            }

            @Test
            func `Radii too small to reach are scaled up`() throws {
                let start: Geo.Point<2> = .init(x: 0, y: 0)
                let end: Geo.Point<2> = .init(x: 10, y: 0)
                let arc = try #require(
                    Geo.Ellipse.Arc(
                        from: start,
                        to: end,
                        rx: 1,
                        ry: 1,
                        xAxisOrientation: .zero,
                        extent: .minor,
                        direction: .positive
                    )
                )
                #expect(abs(arc.semiaxes.major.value - 5) < 1e-10)
                #expect(abs(arc.semiaxes.minor.value - 5) < 1e-10)
            }

            @Test
            func `Zero radius is no arc but a straight line`() throws {
                let start: Geo.Point<2> = .init(x: 1, y: 2)
                let end: Geo.Point<2> = .init(x: 7, y: 5)
                #expect(
                    Geo.Ellipse.Arc(
                        from: start,
                        to: end,
                        rx: 0,
                        ry: 4,
                        xAxisOrientation: .zero,
                        extent: .minor,
                        direction: .positive
                    ) == nil
                )
                let segment = Geo.Path.Segment(
                    from: start,
                    to: end,
                    rx: 0,
                    ry: 4,
                    xAxisOrientation: .zero,
                    extent: .minor,
                    direction: .positive
                )
                #expect(segment == .line(Geo.LineSegment(start: start, end: end)))
                #expect(segment.beziers.count == 1)
            }

            @Test
            func `Coincident endpoints are no arc`() {
                let point: Geo.Point<2> = .init(x: 3, y: 3)
                #expect(
                    Geo.Ellipse.Arc(
                        from: point,
                        to: point,
                        rx: 5,
                        ry: 5,
                        xAxisOrientation: .zero,
                        extent: .minor,
                        direction: .positive
                    ) == nil
                )
            }

            @Test
            func `Path segment keeps a real arc`() {
                let start: Geo.Point<2> = .init(x: 0, y: 0)
                let end: Geo.Point<2> = .init(x: 10, y: 0)
                let segment = Geo.Path.Segment(
                    from: start,
                    to: end,
                    rx: 5,
                    ry: 5,
                    xAxisOrientation: .zero,
                    extent: .minor,
                    direction: .positive
                )
                guard case .ellipticalArc = segment else {
                    Issue.record("expected an elliptical arc, got \(segment)")
                    return
                }
            }
        }
    }
#endif
