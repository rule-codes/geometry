#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Geometry
    import Quantizer
    import Scale
    import Testing

    extension Allocations {
        @Test
        func `Geometry D2 operators counted by hand`() {
            enum GeometryD2Space: Quantizable {
                typealias Scalar = Swift.Double
                static var quantum: Swift.Double { 0.01 }
            }
            typealias GeometryD2 = Geometry<Swift.Double, Swift.Int>
            typealias GeometryD2Quantized = Geometry<Swift.Double, GeometryD2Space>

            let size = GeometryD2.Size<2>(width: GeometryD2.Width(3.0), height: GeometryD2.Height(4.0))
            let uniform = Scale<1, Swift.Double>(2.0)
            let perAxis = Scale<2, Swift.Double>(x: 2.0, y: 3.0)
            let height = GeometryD2.Height(4.0)
            let width = GeometryD2.Width(3.0)
            let quantizedHeight: GeometryD2Quantized.Height = .quantized(4.0)
            let quantizedWidth: GeometryD2Quantized.Width = .quantized(3.0)

            Self.record("*(_:_:)", expected: 0) {
                Benchmark.consume(size * uniform)
                Benchmark.consume(uniform * size)
                Benchmark.consume(size * perAxis)
                Benchmark.consume(perAxis * size)
                Benchmark.consume(height * uniform)
                Benchmark.consume(uniform * height)
                Benchmark.consume(width * uniform)
                Benchmark.consume(uniform * width)
                Benchmark.consume(quantizedHeight * uniform)
                Benchmark.consume(uniform * quantizedHeight)
                Benchmark.consume(quantizedWidth * uniform)
                Benchmark.consume(uniform * quantizedWidth)
            }
            Self.record("/(_:_:)", expected: 0) {
                Benchmark.consume(size / uniform)
                Benchmark.consume(size / perAxis)
                Benchmark.consume(height / height)
                Benchmark.consume(width / width)
            }
            Self.record("+(_:_:)", expected: 0) {
                Benchmark.consume(height + height)
                Benchmark.consume(width + width)
                Benchmark.consume(quantizedHeight + quantizedHeight)
                Benchmark.consume(quantizedWidth + quantizedWidth)
            }
            Self.record("-(_:_:)", expected: 0) {
                Benchmark.consume(height - height)
                Benchmark.consume(width - width)
                Benchmark.consume(quantizedHeight - quantizedHeight)
                Benchmark.consume(quantizedWidth - quantizedWidth)
            }
        }
    }
#endif
