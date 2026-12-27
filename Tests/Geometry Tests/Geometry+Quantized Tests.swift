#if Affine
    import Vector
    import Displacement
    import Scale
    import Quantizer
    @testable import Geometry
    import Space
    import Testing

    private enum TestSpace: Quantizable {}

    extension TestSpace {
        typealias Scalar = Double
        static var quantum: Double { 0.01 }
    }

    private typealias QGeometry = Geometry<Double, TestSpace>

    enum `Geometry+Quantized Tests` {}

    extension `Geometry+Quantized Tests` {
        @Suite
        struct `Geometry+Quantized` {
        }
    }

    extension `Geometry+Quantized Tests`.`Geometry+Quantized` {
        @Suite
        struct `Rectangle` {

            @Test
            func `computed corners are quantized`() throws {
                let rect = QGeometry.Rectangle(
                    x: .quantized(84.0),
                    y: .quantized(100.0),
                    width: .quantized(65.4),
                    height: .quantized(43.6)
                )

                #expect(try rect.llx.ticks == 8400)
                #expect(try rect.urx.ticks == 14940)
                #expect(try rect.lly.ticks == 10000)
                #expect(try rect.ury.ticks == 14360)
            }

            @Test
            func `adjacent rectangles align exactly`() throws {
                let startY: QGeometry.Y = .quantized(84.0)
                let rowHeight: QGeometry.Height = .quantized(21.8)

                let row1 = QGeometry.Rectangle(
                    x: .quantized(0),
                    y: startY,
                    width: .quantized(100),
                    height: rowHeight
                )
                let row2 = QGeometry.Rectangle(
                    x: .quantized(0),
                    y: row1.ury,
                    width: .quantized(100),
                    height: rowHeight
                )
                let row3 = QGeometry.Rectangle(
                    x: .quantized(0),
                    y: row2.ury,
                    width: .quantized(100),
                    height: rowHeight
                )

                let spanHeight: QGeometry.Height = .quantized(65.4)
                let span = QGeometry.Rectangle(
                    x: .quantized(0),
                    y: startY,
                    width: .quantized(100),
                    height: spanHeight
                )

                #expect(try row3.ury.ticks == span.ury.ticks)
            }

            @Test
            func `accumulated row heights match span`() throws {
                let startY: QGeometry.Y = .quantized(84.0)
                let rowHeight: QGeometry.Height = .quantized(21.8)

                let row1 = QGeometry.Rectangle(
                    x: .quantized(0),
                    y: startY,
                    width: .quantized(100),
                    height: rowHeight
                )
                let row2 = QGeometry.Rectangle(
                    x: .quantized(0),
                    y: row1.ury,
                    width: .quantized(100),
                    height: rowHeight
                )
                let row3 = QGeometry.Rectangle(
                    x: .quantized(0),
                    y: row2.ury,
                    width: .quantized(100),
                    height: rowHeight
                )

                #expect(try row1.ury.ticks == 10580)
                #expect(try row2.ury.ticks == 12760)
                #expect(try row3.ury.ticks == 14940)

                let spanHeight: QGeometry.Height = .quantized(65.4)
                let span = QGeometry.Rectangle(
                    x: .quantized(0),
                    y: startY,
                    width: .quantized(100),
                    height: spanHeight
                )
                #expect(try span.ury.ticks == 14940)
            }
        }
    }
#endif
