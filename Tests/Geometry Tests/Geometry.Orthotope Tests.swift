#if Affine
    import Vector
    import Displacement
    import Scale
    import Quantizer
    @testable import Geometry
    import Testing

    enum `Geometry.Orthotope Tests` {}

    extension `Geometry.Orthotope Tests` {
        @Suite
        struct `Geometry.Orthotope - Integer corners` {
            @Test
            func `Even extents keep their corners`() throws {
                let rect = try #require(
                    Geometry<Int, Void>.Rectangle(llx: 1, lly: 2, urx: 7, ury: 12)
                )
                #expect(rect.center == Geometry<Int, Void>.Point(x: 4, y: 7))
                #expect(rect.halfExtents.width == 3)
                #expect(rect.halfExtents.height == 5)
            }

            @Test
            func `Odd width is refused`() {
                #expect(Geometry<Int, Void>.Rectangle(llx: 0, lly: 0, urx: 5, ury: 4) == nil)
            }

            @Test
            func `Odd height is refused`() {
                #expect(Geometry<Int, Void>.Rectangle(llx: 0, lly: 0, urx: 4, ury: 3) == nil)
            }

            @Test
            func `Origin and size form refuses odd extents`() {
                #expect(Geometry<Int, Void>.Rectangle(x: 0, y: 0, width: 4, height: 6) != nil)
                #expect(Geometry<Int, Void>.Rectangle(x: 0, y: 0, width: 3, height: 6) == nil)
            }
        }
    }

    extension `Geometry.Orthotope Tests` {
        @Suite
        struct `Geometry.Orthotope - Points at fractions` {
            private typealias Plane = Geometry<Double, Void>

            @Test
            func `A point at fractions of the extents runs from the least corner, and beyond it`() {
                let rect = Plane.Rectangle(llx: 10, lly: 20, urx: 50, ury: 120)
                #expect(rect.point(at: Scale(x: 0, y: 0)) == Plane.Point<2>([10, 20]))
                #expect(rect.point(at: Scale(x: 1, y: 1)) == Plane.Point<2>([50, 120]))
                #expect(rect.point(at: Scale(x: 0.5, y: 0.5)) == rect.center)
                #expect(rect.point(at: Scale(x: 0.25, y: 1.5)) == Plane.Point<2>([20, 170]))
                #expect(rect.point(at: Scale(x: -0.5, y: 0)) == Plane.Point<2>([-10, 20]))
            }
        }
    }

    extension `Geometry.Orthotope Tests` {
        @Suite
        struct `Geometry.Rectangle of integers - limits` {
            @Test
            func `corners at the ends of the scalar have a middle`() {
                let whole = Geometry<Int, Void>.Rectangle(llx: .init(.min), lly: 0, urx: .init(.max - 1), ury: 2)
                #expect(whole?.center.x.underlying == -1)
                #expect(whole?.halfExtents.width.underlying == .max)
                let back = Geometry<Int, Void>.Rectangle(llx: .init(.max - 1), lly: 0, urx: .init(.min), ury: 2)
                #expect(back?.center.x.underlying == -1)
                #expect(back?.halfExtents.width.underlying == -.max)
                #expect(Geometry<Int, Void>.Rectangle(llx: .init(.min), lly: 0, urx: .init(.max), ury: 2) == nil)
            }

            @Test
            func `every pair of corners gives the middle and half of the exact sum and difference`() {
                for low in Int8.min...Int8.max {
                    for high in Int8.min...Int8.max {
                        let (sum, difference) = (Int(low) + Int(high), Int(high) - Int(low))
                        let square = Geometry<Int8, Void>.Rectangle(llx: .init(low), lly: .init(low), urx: .init(high), ury: .init(high))
                        let isRight =
                            difference % 2 == 0
                            ? square.map {
                                Int($0.center.y.underlying) * 2 == sum && Int($0.halfExtents.width.underlying) * 2 == difference
                                    && $0.center.x.underlying == $0.center.y.underlying
                                    && $0.halfExtents.height.underlying == $0.halfExtents.width.underlying
                            } ?? false : square == nil
                        guard isRight else {
                            Issue.record("from \(low) to \(high)")
                            return
                        }
                    }
                }
            }

            @Test
            func `an unsigned rectangle has no corners the wrong way round`() {
                #expect(Geometry<UInt8, Void>.Rectangle(llx: 4, lly: 0, urx: 2, ury: 2) == nil)
                #expect(Geometry<UInt8, Void>.Rectangle(llx: 0, lly: 4, urx: 2, ury: 2) == nil)
                #expect(Geometry<UInt8, Void>.Rectangle(llx: 0, lly: 0, urx: 254, ury: 0)?.center.x.underlying == 127)
            }

            @Test
            func `a rectangle that ends past the scalar is none`() {
                #expect(Geometry<Int, Void>.Rectangle(x: .init(.max), y: 0, width: 2, height: 2) == nil)
                #expect(Geometry<Int, Void>.Rectangle(x: 0, y: .init(.max), width: 2, height: 2) == nil)
                #expect(Geometry<Int, Void>.Rectangle(x: .init(.max - 2), y: 0, width: 2, height: 2)?.center.x.underlying == .max - 1)
            }

            @Test
            func `a share of a box is measured from its low corner`() {
                let box = Geometry<Double, Void>.Orthotope<3>(
                    center: .init(x: 10, y: 20, z: 30),
                    halfExtents: .init(width: 1, height: 2, depth: 3)
                )
                #expect(box.point(at: Scale([0, 0.5, 1])) == Geometry<Double, Void>.Point(x: 9, y: 20, z: 33))
            }
        }
    }
#endif
