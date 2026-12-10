#if Affine
    import Vector
    import Displacement
    import Scale
    import Quantizer
    @testable import Geometry
    import Space
    import Numeric
    import Testing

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

    private func isApprox(_ a: Angle.Radian.Value<Double>, _ b: Angle.Radian.Value<Double>, tol: Double = 1e-10) -> Bool {
        let diff = a - b
        return diff > Angle.Radian.Value(_unchecked: -tol) && diff < Angle.Radian.Value(_unchecked: tol)
    }

    private func isApproxScalar(_ a: Double, _ b: Double, tol: Double = 1e-10) -> Bool {
        return abs(a - b) < tol
    }

    enum `Geometry.Arc Tests` {}

    extension `Geometry.Arc Tests` {
        @Suite
        struct `Geometry.Arc - Initialization` {
            @Test
            func `Arc initialization`() throws {
                let arc = try #require(
                    Geometry<Double, Void>.Arc(
                        center: .init(x: 10, y: 20),
                        radius: 5,
                        start: .zero,
                        end: .pi.full
                    )
                )
                #expect(arc.center.x == X(10))
                #expect(arc.center.y == Y(20))
                #expect(arc.radius.value == 5)
                #expect(arc.start == .zero)
                #expect(isApprox(arc.end, .pi.full))
            }

            @Test
            func `Full circle arc`() throws {
                let arc = try #require(Geometry<Double, Void>.Arc.circle(center: .zero, radius: 5))
                #expect(arc.start == .zero)
                #expect(isApprox(arc.end, .pi.two))
                #expect(arc.isFullCircle)
            }

            @Test
            func `Semicircle arc`() throws {
                let arc = try #require(Geometry<Double, Void>.Arc.semicircle(center: .zero, radius: 5))
                #expect(arc.start == .zero)
                #expect(isApprox(arc.end, .pi.full))
            }

            @Test
            func `Quarter circle arc`() throws {
                let arc = try #require(Geometry<Double, Void>.Arc.quadrant(center: .zero, radius: 5))
                #expect(arc.start == .zero)
                #expect(isApprox(arc.end, .pi.half))
            }

            @Test
            func `Quarter circle with start angle`() throws {
                let arc = try #require(
                    Geometry<Double, Void>.Arc.quadrant(
                        center: .zero,
                        radius: 5,
                        start: .pi.half
                    )
                )
                #expect(isApprox(arc.start, .pi.half))
                #expect(isApprox(arc.end, .pi.full))
            }
        }
    }

    extension `Geometry.Arc Tests` {
        @Suite
        struct `Geometry.Arc - Properties` {
            @Test
            func `Sweep angle`() throws {
                let arc = try #require(
                    Geometry<Double, Void>.Arc(
                        center: .zero,
                        radius: 5,
                        start: .zero,
                        end: .pi.full
                    )
                )
                #expect(isApprox(arc.sweep, .pi.full))
            }

            @Test
            func `Counter-clockwise sweep`() throws {
                let arc = try #require(
                    Geometry<Double, Void>.Arc(
                        center: .zero,
                        radius: 5,
                        start: .zero,
                        end: .pi.full
                    )
                )
                #expect(arc.isCounterClockwise)
            }

            @Test
            func `Clockwise sweep`() throws {
                let arc = try #require(
                    Geometry<Double, Void>.Arc(
                        center: .zero,
                        radius: 5,
                        start: .pi.full,
                        end: .zero
                    )
                )
                #expect(!arc.isCounterClockwise)
            }

            @Test
            func `Is full circle`() throws {
                let full = try #require(Geometry<Double, Void>.Arc.circle(center: .zero, radius: 5))
                #expect(full.isFullCircle)

                let half = try #require(Geometry<Double, Void>.Arc.semicircle(center: .zero, radius: 5))
                #expect(!half.isFullCircle)
            }
        }
    }

    extension `Geometry.Arc Tests` {
        @Suite
        struct `Geometry.Arc - Endpoints` {
            @Test
            func `Start point`() throws {
                let arc = try #require(
                    Geometry<Double, Void>.Arc(
                        center: .zero,
                        radius: 5,
                        start: .zero,
                        end: .pi.full
                    )
                )
                #expect(isApprox(arc.point(at: 0).x, X(5)))
                #expect(isApprox(arc.point(at: 0).y, Y(0)))
            }

            @Test
            func `End point`() throws {
                let arc = try #require(
                    Geometry<Double, Void>.Arc(
                        center: .zero,
                        radius: 5,
                        start: .zero,
                        end: .pi.full
                    )
                )
                #expect(isApprox(arc.point(at: 1).x, X(-5)))
                #expect(isApprox(arc.point(at: 1).y, Y(0)))
            }

            @Test
            func `Mid point`() throws {
                let arc = try #require(
                    Geometry<Double, Void>.Arc(
                        center: .zero,
                        radius: 5,
                        start: .zero,
                        end: .pi.full
                    )
                )
                #expect(isApprox(arc.point(at: 0.5).x, X(0)))
                #expect(isApprox(arc.point(at: 0.5).y, Y(5)))
            }

            @Test
            func `Start point with offset center`() throws {
                let arc = try #require(
                    Geometry<Double, Void>.Arc(
                        center: .init(x: 10, y: 20),
                        radius: 5,
                        start: .zero,
                        end: .pi.full
                    )
                )
                #expect(isApprox(arc.point(at: 0).x, X(15)))
                #expect(isApprox(arc.point(at: 0).y, Y(20)))
            }
        }
    }

    extension `Geometry.Arc Tests` {
        @Suite
        struct `Geometry.Arc - Parametric Points` {
            @Test
            func `Point at t=0`() throws {
                let arc = try #require(
                    Geometry<Double, Void>.Arc(
                        center: .zero,
                        radius: 5,
                        start: .zero,
                        end: .pi.full
                    )
                )
                let point = arc.point(at: 0)
                #expect(isApprox(point.x, arc.point(at: 0).x))
                #expect(isApprox(point.y, arc.point(at: 0).y))
            }

            @Test
            func `Point at t=1`() throws {
                let arc = try #require(
                    Geometry<Double, Void>.Arc(
                        center: .zero,
                        radius: 5,
                        start: .zero,
                        end: .pi.full
                    )
                )
                let point = arc.point(at: 1)
                #expect(isApprox(point.x, arc.point(at: 1).x))
                #expect(isApprox(point.y, arc.point(at: 1).y))
            }

            @Test
            func `Point at t=0.5`() throws {
                let arc = try #require(
                    Geometry<Double, Void>.Arc(
                        center: .zero,
                        radius: 5,
                        start: .zero,
                        end: .pi.full
                    )
                )
                let point = arc.point(at: 0.5)
                #expect(isApprox(point.x, arc.point(at: 0.5).x))
                #expect(isApprox(point.y, arc.point(at: 0.5).y))
            }
        }
    }

    extension `Geometry.Arc Tests` {
        @Suite
        struct `Geometry.Arc - Tangent` {
            @Test
            func `Tangent at t=0`() throws {
                let arc = try #require(
                    Geometry<Double, Void>.Arc(
                        center: .zero,
                        radius: 5,
                        start: .zero,
                        end: .pi.full
                    )
                )
                let tangent = arc.tangent(at: 0)
                #expect(isApprox(tangent.dx, Dx(0)))
                #expect(isApprox(tangent.dy, Dy(1)))
            }

            @Test
            func `Tangent at t=0.5`() throws {
                let arc = try #require(
                    Geometry<Double, Void>.Arc(
                        center: .zero,
                        radius: 5,
                        start: .zero,
                        end: .pi.full
                    )
                )
                let tangent = arc.tangent(at: 0.5)
                #expect(isApprox(tangent.dx, Dx(-1)))
                #expect(isApprox(tangent.dy, Dy(0)))
            }
        }
    }

    extension `Geometry.Arc Tests` {
        @Suite
        struct `Geometry.Arc - Length` {
            @Test
            func `Length of semicircle`() throws {
                let arc = try #require(Geometry<Double, Void>.Arc.semicircle(center: .zero, radius: 5))
                #expect(isApprox(arc.length, Distance.quantized(5 * Double.pi)))
            }

            @Test
            func `Length of full circle`() throws {
                let arc = try #require(Geometry<Double, Void>.Arc.circle(center: .zero, radius: 5))
                #expect(isApprox(arc.length, Distance.quantized(10 * Double.pi)))
            }

            @Test
            func `Length of quarter circle`() throws {
                let arc = try #require(Geometry<Double, Void>.Arc.quadrant(center: .zero, radius: 4))
                #expect(isApprox(arc.length, Distance.quantized(2 * Double.pi)))
            }
        }
    }

    extension `Geometry.Arc Tests` {
        @Suite
        struct `Geometry.Arc - Bounding Box` {
            @Test
            func `Bounding box of quarter circle`() throws {
                let arc = try #require(Geometry<Double, Void>.Arc.quadrant(center: .zero, radius: 5))
                let bbox = arc.boundingBox
                #expect(isApprox(bbox.llx, X(0)))
                #expect(isApprox(bbox.lly, Y(0)))
                #expect(isApprox(bbox.urx, X(5)))
                #expect(isApprox(bbox.ury, Y(5)))
            }

            @Test
            func `Bounding box of semicircle`() throws {
                let arc = try #require(Geometry<Double, Void>.Arc.semicircle(center: .zero, radius: 5))
                let bbox = arc.boundingBox
                #expect(isApprox(bbox.llx, X(-5)))
                #expect(isApprox(bbox.lly, Y(0)))
                #expect(isApprox(bbox.urx, X(5)))
                #expect(isApprox(bbox.ury, Y(5)))
            }

            @Test
            func `Bounding box of full circle`() throws {
                let arc = try #require(Geometry<Double, Void>.Arc.circle(center: .zero, radius: 5))
                let bbox = arc.boundingBox
                #expect(isApprox(bbox.llx, X(-5)))
                #expect(isApprox(bbox.lly, Y(-5)))
                #expect(isApprox(bbox.urx, X(5)))
                #expect(isApprox(bbox.ury, Y(5)))
            }
        }
    }

    extension `Geometry.Arc Tests` {
        @Suite
        struct `Geometry.Arc - Containment` {
            @Test
            func `Contains point on arc`() throws {
                let arc = try #require(Geometry<Double, Void>.Arc.quadrant(center: .zero, radius: 5))
                let x = 5 * Double.math.cos(Double.pi / 4)
                let y = 5 * Double.math.sin(Double.pi / 4)
                let point: Geometry<Double, Void>.Point<2> = .init(
                    x: Geometry<Double, Void>.X.quantized(x),
                    y: Geometry<Double, Void>.Y.quantized(y)
                )
                #expect(arc.contains(point))
            }

            @Test
            func `Does not contain point outside arc range`() throws {
                let arc = try #require(Geometry<Double, Void>.Arc.quadrant(center: .zero, radius: 5))
                let point: Geometry<Double, Void>.Point<2> = .init(x: -5, y: 0)
                #expect(!arc.contains(point))
            }

            @Test
            func `Does not contain point at wrong radius`() throws {
                let arc = try #require(Geometry<Double, Void>.Arc.quadrant(center: .zero, radius: 5))
                let point: Geometry<Double, Void>.Point<2> = .init(x: 3, y: 3)
                #expect(!arc.contains(point))
            }
        }
    }

    extension `Geometry.Arc Tests` {
        @Suite
        struct `Geometry.Arc - Transformations` {
            @Test
            func `Translation`() throws {
                let arc = try #require(Geometry<Double, Void>.Arc.semicircle(center: .zero, radius: 5))
                let translated = arc.translated(by: .init(dx: 10, dy: 20), using: Geometry<Double, Void>.Point<2>.cartesian)
                #expect(translated.center.x == X(10))
                #expect(translated.center.y == Y(20))
                #expect(translated.radius.value == 5)
            }

            @Test
            func `Scaling`() throws {
                let arc = try #require(Geometry<Double, Void>.Arc.semicircle(center: .zero, radius: 5))
                let scaled = try #require(arc.scaled(by: 2))
                #expect(scaled.radius.value == 10)
                #expect(scaled.start == arc.start)
                #expect(scaled.end == arc.end)
            }

            @Test
            func `Reversed arc`() throws {
                let arc = try #require(
                    Geometry<Double, Void>.Arc(
                        center: .zero,
                        radius: 5,
                        start: .zero,
                        end: .pi.full
                    )
                )
                let reversed = try arc.reversed()
                #expect(reversed.start == arc.end)
                #expect(reversed.end == arc.start)
            }
        }
    }

    extension `Geometry.Arc Tests` {
        @Suite
        struct `Geometry.Arc - Bezier Conversion` {
            @Test
            func `Quarter arc to Beziers`() throws {
                let arc = try #require(Geometry<Double, Void>.Arc.quadrant(center: .zero, radius: 5))
                let beziers = [Geometry<Double, Void>.Bezier](arc: arc)
                #expect(beziers.count == 1)
                #expect(beziers[0].degree == 3)
            }

            @Test
            func `Semicircle to Beziers`() throws {
                let arc = try #require(Geometry<Double, Void>.Arc.semicircle(center: .zero, radius: 5))
                let beziers = [Geometry<Double, Void>.Bezier](arc: arc)
                #expect(beziers.count == 2)
            }

            @Test
            func `Full circle to Beziers`() throws {
                let arc = try #require(Geometry<Double, Void>.Arc.circle(center: .zero, radius: 5))
                let beziers = [Geometry<Double, Void>.Bezier](arc: arc)
                #expect(beziers.count == 4)
            }

            @Test
            func `Beziers start and end match arc`() throws {
                let arc = try #require(Geometry<Double, Void>.Arc.quadrant(center: .zero, radius: 5))
                let beziers = [Geometry<Double, Void>.Bezier](arc: arc)

                let firstBezier = beziers.first!
                #expect(isApprox(firstBezier.start.x, arc.point(at: 0).x))
                #expect(isApprox(firstBezier.start.y, arc.point(at: 0).y))

                let lastBezier = beziers.last!
                #expect(isApprox(lastBezier.end.x, arc.point(at: 1).x))
                #expect(isApprox(lastBezier.end.y, arc.point(at: 1).y))
            }
        }
    }

    extension `Geometry.Arc Tests` {
        @Suite
        struct `Geometry.Arc - Bezier segment limit` {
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

            static func arc(_ start: Double, _ end: Double) -> Geometry<Double, Void>.Arc? {
                .init(center: .zero, radius: 5, start: Angle.Radian.Value(_unchecked: start), end: Angle.Radian.Value(_unchecked: end))
            }

            @Test
            func `segment demand follows quarter turns up to the 4096 limit and is empty beyond it or when non-finite`() {
                for c in Self.counts {
                    let count = Self.arc(c.start, c.end).map { [Geometry<Double, Void>.Bezier](arc: $0).count } ?? 0
                    #expect(count == c.segments, "\(c.start) to \(c.end)")
                }
            }

            @Test
            func `the limit is 4096 segments`() {
                #expect(Geometry<Double, Void>.arcBezierSegmentLimit == 4096)
            }

            @Test(arguments: [5.0, -5.0])
            func `a two-and-a-half-turn arc keeps its multi-turn endpoint`(_ quarters: Double) throws {
                let arc = try #require(Self.arc(0, quarters * Self.quarter))
                let last = try #require([Geometry<Double, Void>.Bezier](arc: arc).last)
                #expect(isApprox(last.end.x, arc.point(at: 1).x))
                #expect(isApprox(last.end.y, arc.point(at: 1).y))
            }
        }
    }
#endif
