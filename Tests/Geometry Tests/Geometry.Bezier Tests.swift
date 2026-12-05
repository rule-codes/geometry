#if Affine
    import Cardinal
    import Vector
    import Displacement
    import Scale
    import Quantizer
    @testable import Geometry
    import Space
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

    enum `Geometry.Bezier Tests` {}

    extension `Geometry.Bezier Tests` {
        @Suite
        struct `Geometry.Bezier - Initialization` {
            @Test
            func `Bezier initialization`() {
                let bezier: Geometry<Double, Void>.Bezier = .init(controlPoints: [
                    .init(x: 0, y: 0),
                    .init(x: 1, y: 2),
                    .init(x: 3, y: 2),
                    .init(x: 4, y: 0),
                ])
                #expect(bezier.controlPoints.count == 4)
            }

            @Test
            func `Linear Bezier`() {
                let bezier: Geometry<Double, Void>.Bezier = .linear(
                    from: .init(x: 0, y: 0),
                    to: .init(x: 10, y: 10)
                )
                #expect(bezier.degree == 1)
                #expect(bezier.controlPoints.count == 2)
            }

            @Test
            func `Quadratic Bezier`() {
                let bezier: Geometry<Double, Void>.Bezier = .quadratic(
                    from: .init(x: 0, y: 0),
                    control: .init(x: 5, y: 10),
                    to: .init(x: 10, y: 0)
                )
                #expect(bezier.degree == 2)
                #expect(bezier.controlPoints.count == 3)
            }

            @Test
            func `Cubic Bezier`() {
                let bezier: Geometry<Double, Void>.Bezier = .cubic(
                    from: .init(x: 0, y: 0),
                    control1: .init(x: 1, y: 2),
                    control2: .init(x: 3, y: 2),
                    to: .init(x: 4, y: 0)
                )
                #expect(bezier.degree == 3)
                #expect(bezier.controlPoints.count == 4)
            }
        }
    }

    extension `Geometry.Bezier Tests` {
        @Suite
        struct `Geometry.Bezier - Properties` {
            @Test
            func `Degree property`() {
                let linear: Geometry<Double, Void>.Bezier = .linear(from: .zero, to: .init(x: 1, y: 1))
                #expect(linear.degree == 1)

                let cubic: Geometry<Double, Void>.Bezier = .cubic(
                    from: .zero,
                    control1: .init(x: 1, y: 1),
                    control2: .init(x: 2, y: 1),
                    to: .init(x: 3, y: 0)
                )
                #expect(cubic.degree == 3)
            }

            @Test
            func `isValid`() {
                let valid: Geometry<Double, Void>.Bezier = .linear(from: .zero, to: .init(x: 1, y: 1))
                #expect(valid.isValid)

                let invalid: Geometry<Double, Void>.Bezier = .init(controlPoints: [.zero])
                #expect(!invalid.isValid)
            }

            @Test
            func `Start and end points`() {
                let bezier: Geometry<Double, Void>.Bezier = .cubic(
                    from: .init(x: 1, y: 2),
                    control1: .init(x: 3, y: 4),
                    control2: .init(x: 5, y: 6),
                    to: .init(x: 7, y: 8)
                )
                #expect(bezier.start?.x == 1)
                #expect(bezier.start?.y == 2)
                #expect(bezier.end?.x == 7)
                #expect(bezier.end?.y == 8)
            }
        }
    }

    extension `Geometry.Bezier Tests` {
        @Suite
        struct `Geometry.Bezier - Evaluation` {
            @Test
            func `Point at t=0`() {
                let bezier: Geometry<Double, Void>.Bezier = .cubic(
                    from: .init(x: 0, y: 0),
                    control1: .init(x: 1, y: 2),
                    control2: .init(x: 3, y: 2),
                    to: .init(x: 4, y: 0)
                )
                let point = bezier.point(at: 0)
                #expect(point != nil)
                #expect(isApprox(point!.x, X(0)))
                #expect(isApprox(point!.y, Y(0)))
            }

            @Test
            func `Point at t=1`() {
                let bezier: Geometry<Double, Void>.Bezier = .cubic(
                    from: .init(x: 0, y: 0),
                    control1: .init(x: 1, y: 2),
                    control2: .init(x: 3, y: 2),
                    to: .init(x: 4, y: 0)
                )
                let point = bezier.point(at: 1)
                #expect(point != nil)
                #expect(isApprox(point!.x, X(4)))
                #expect(isApprox(point!.y, Y(0)))
            }

            @Test
            func `Point at t=0.5 for linear`() {
                let bezier: Geometry<Double, Void>.Bezier = .linear(
                    from: .init(x: 0, y: 0),
                    to: .init(x: 10, y: 10)
                )
                let point = bezier.point(at: 0.5)!
                #expect(isApprox(point.x, X(5)))
                #expect(isApprox(point.y, Y(5)))
            }

            @Test
            func `Point at t=0.5 for quadratic`() {
                let bezier: Geometry<Double, Void>.Bezier = .quadratic(
                    from: .init(x: 0, y: 0),
                    control: .init(x: 2, y: 4),
                    to: .init(x: 4, y: 0)
                )
                let point = bezier.point(at: 0.5)!
                #expect(isApprox(point.x, X(2)))
                #expect(isApprox(point.y, Y(2)))
            }
        }
    }

    extension `Geometry.Bezier Tests` {
        @Suite
        struct `Geometry.Bezier - Derivative` {
            @Test
            func `Derivative of linear`() {
                let bezier: Geometry<Double, Void>.Bezier = .linear(
                    from: .init(x: 0, y: 0),
                    to: .init(x: 10, y: 20)
                )
                let deriv = bezier.derivative(at: 0.5)!
                #expect(isApprox(deriv.dx, Dx(10)))
                #expect(isApprox(deriv.dy, Dy(20)))
            }

            @Test
            func `Tangent is unit vector`() {
                let bezier: Geometry<Double, Void>.Bezier = .cubic(
                    from: .init(x: 0, y: 0),
                    control1: .init(x: 1, y: 2),
                    control2: .init(x: 3, y: 2),
                    to: .init(x: 4, y: 0)
                )
                let tangent = bezier.tangent(at: 0.5)!
                let expectedLength: Double = 1.0
                #expect(abs(tangent.length.underlying - expectedLength) < 1e-10)
            }

            @Test
            func `Normal perpendicular to tangent`() {
                let bezier: Geometry<Double, Void>.Bezier = .cubic(
                    from: .init(x: 0, y: 0),
                    control1: .init(x: 1, y: 2),
                    control2: .init(x: 3, y: 2),
                    to: .init(x: 4, y: 0)
                )
                let tangent = bezier.tangent(at: 0.5)!
                let normal = bezier.normal(at: 0.5)!

                #expect(isApproxScalar(tangent.dot(normal), 0))
            }
        }
    }

    extension `Geometry.Bezier Tests` {
        @Suite
        struct `Geometry.Bezier - Subdivision` {
            @Test
            func `Split at t=0.5`() {
                let bezier: Geometry<Double, Void>.Bezier = .cubic(
                    from: .init(x: 0, y: 0),
                    control1: .init(x: 0, y: 10),
                    control2: .init(x: 10, y: 10),
                    to: .init(x: 10, y: 0)
                )
                let split = bezier.split(at: 0.5)!

                #expect(isApprox(split.left.start!.x, X(0)))
                #expect(isApprox(split.left.start!.y, Y(0)))

                #expect(isApprox(split.right.end!.x, X(10)))
                #expect(isApprox(split.right.end!.y, Y(0)))

                let midpoint = bezier.point(at: 0.5)!
                #expect(isApprox(split.left.end!.x, midpoint.x))
                #expect(isApprox(split.right.start!.x, midpoint.x))
            }

            @Test
            func `Subdivide into segments`() {
                let bezier: Geometry<Double, Void>.Bezier = .cubic(
                    from: .init(x: 0, y: 0),
                    control1: .init(x: 1, y: 2),
                    control2: .init(x: 3, y: 2),
                    to: .init(x: 4, y: 0)
                )
                let points = bezier.subdivide(into: 10 as Cardinal)
                #expect(points.count == 11)

                #expect(isApprox(points[0].x, X(0)))
                #expect(isApprox(points[10].x, X(4)))
            }
        }
    }

    extension `Geometry.Bezier Tests` {
        @Suite
        struct `Geometry.Bezier - Bounding Box` {
            @Test
            func `Conservative bounding box`() {
                let bezier: Geometry<Double, Void>.Bezier = .cubic(
                    from: .init(x: 0, y: 0),
                    control1: .init(x: 1, y: 10),
                    control2: .init(x: 3, y: 10),
                    to: .init(x: 4, y: 0)
                )
                let bbox = bezier.boundingBoxConservative!
                #expect(bbox.llx == X(0))
                #expect(bbox.lly == Y(0))
                #expect(bbox.urx == X(4))
                #expect(bbox.ury == Y(10))
            }
        }
    }

    extension `Geometry.Bezier Tests` {
        @Suite
        struct `Geometry.Bezier - Length` {
            @Test
            func `Length of linear Bezier`() {
                let bezier: Geometry<Double, Void>.Bezier = .linear(
                    from: .init(x: 0, y: 0),
                    to: .init(x: 3, y: 4)
                )
                let length = bezier.length(segments: 100 as Cardinal)
                #expect(abs(length - 5) < 0.01)
            }

            @Test
            func `Length approximation`() {
                let bezier: Geometry<Double, Void>.Bezier = .cubic(
                    from: .init(x: 0, y: 0),
                    control1: .init(x: 0, y: 10),
                    control2: .init(x: 10, y: 10),
                    to: .init(x: 10, y: 0)
                )
                let length = bezier.length(segments: 1000 as Cardinal)
                #expect(length > 10)
                #expect(length < 30)
            }
        }
    }

    extension `Geometry.Bezier Tests` {
        @Suite
        struct `Geometry.Bezier - Transformations` {
            @Test
            func `Translation`() {
                let bezier: Geometry<Double, Void>.Bezier = .linear(
                    from: .init(x: 0, y: 0),
                    to: .init(x: 10, y: 10)
                )
                let translated = bezier.translated(by: .init(dx: 5, dy: 5), using: Geometry<Double, Void>.Point<2>.cartesian)
                #expect(translated.start?.x == X(5))
                #expect(translated.start?.y == Y(5))
                #expect(translated.end?.x == X(15))
                #expect(translated.end?.y == Y(15))
            }

            @Test
            func `Scaling about point`() {
                let bezier: Geometry<Double, Void>.Bezier = .linear(
                    from: .init(x: 0, y: 0),
                    to: .init(x: 10, y: 0)
                )
                let scaled = bezier.scaled(by: 2, about: bezier.start!)
                #expect(scaled.start?.x == X(0))
                #expect(scaled.end?.x == X(20))
            }

            @Test
            func `Reversed curve`() {
                let bezier: Geometry<Double, Void>.Bezier = .cubic(
                    from: .init(x: 0, y: 0),
                    control1: .init(x: 1, y: 2),
                    control2: .init(x: 3, y: 2),
                    to: .init(x: 4, y: 0)
                )
                let reversed = bezier.reversed
                #expect(reversed.start?.x == X(4))
                #expect(reversed.end?.x == X(0))
            }
        }
    }

    extension `Geometry.Bezier Tests` {
        @Suite
        struct `Geometry.Bezier - Ellipse Approximation` {
            @Test
            func `Approximating unit circle`() {
                let circle: Geometry<Double, Void>.Circle = .unit
                let beziers = Geometry<Double, Void>.Bezier.approximating(circle)
                #expect(beziers.count == 4)

                for b in beziers {
                    #expect(b.degree == 3)
                }

                #expect(isApprox(beziers[0].start!.x, X(1)))
                #expect(isApprox(beziers[0].start!.y, Y(0)))

                #expect(isApprox(beziers[3].end!.x, X(1)))
                #expect(isApprox(beziers[3].end!.y, Y(0)))
            }

            @Test
            func `Approximating ellipse`() {
                let ellipse: Geometry<Double, Void>.Ellipse = .init(semimajor: 10, semiminor: 5)
                let beziers = Geometry<Double, Void>.Bezier.approximating(ellipse)
                #expect(beziers.count == 4)

                #expect(isApprox(beziers[0].start!.x, X(10)))
                #expect(isApprox(beziers[0].start!.y, Y(0)))

                #expect(isApprox(beziers[1].start!.x, X(0)))
                #expect(isApprox(beziers[1].start!.y, Y(5)))
            }

            @Test
            func `Bezier approximation is continuous`() {
                let ellipse: Geometry<Double, Void>.Ellipse = .init(
                    center: .init(x: 5, y: 5),
                    semimajor: 10,
                    semiminor: 5
                )
                let beziers = Geometry<Double, Void>.Bezier.approximating(ellipse)

                (0..<3).forEach { i in
                    let end = beziers[i].end!
                    let start = beziers[i + 1].start!
                    #expect(isApprox(end.x, start.x))
                    #expect(isApprox(end.y, start.y))
                }

                let lastEnd = beziers[3].end!
                let firstStart = beziers[0].start!
                #expect(isApprox(lastEnd.x, firstStart.x))
                #expect(isApprox(lastEnd.y, firstStart.y))
            }
        }
    }

    extension `Geometry.Bezier Tests` {
        @Suite
        struct `Geometry.Bezier - Functorial Map` {
            @Test
            func `Bezier map to different scalar type`() {
                let bezier: Geometry<Double, Void>.Bezier = .linear(
                    from: .init(x: 0, y: 0),
                    to: .init(x: 10, y: 20)
                )
                let mapped: Geometry<Float, Void>.Bezier = bezier.map { Float($0) }
                let expectedStartX: Geometry<Float, Void>.X = 0
                let expectedEndX: Geometry<Float, Void>.X = 10
                #expect(mapped.start?.x == expectedStartX)
                #expect(mapped.end?.x == expectedEndX)
            }
        }
    }
#endif
