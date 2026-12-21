#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Displacement
    import Geometry
    import Inset
    import Orthotope
    import Scale
    import Tagged
    import Testing

    extension Allocations {
        @Test
        func `Geometry orthotope made by hand`() throws {
            typealias GeometryB = Geometry<Swift.Double, Swift.Int>
            typealias GeometryI = Geometry<Swift.Int, Swift.Int>
            let x = GeometryB.X(1.0)
            let y = GeometryB.Y(2.0)
            let ux = GeometryB.X(5.0)
            let uy = GeometryB.Y(6.0)
            let width = GeometryB.Width(4.0)
            let height = GeometryB.Height(4.0)
            let ix = GeometryI.X(0)
            let iy = GeometryI.Y(0)
            let iux = GeometryI.X(4)
            let iuy = GeometryI.Y(4)
            let iwidth = GeometryI.Width(4)
            let iheight = GeometryI.Height(4)
            let center = GeometryB.Point<2>([1.0, 2.0])
            let half = GeometryB.Size<2>([2.0, 3.0])
            let box = GeometryB.Rectangle(center: center, halfExtents: half)
            let tagged = try box.validated()
            Self.record("Geometry.Orthotope.init(center:halfExtents:)", expected: 0) {
                Benchmark.consume(GeometryB.Rectangle(center: center, halfExtents: half))
            }
            Self.record("Geometry.Orthotope.init(halfExtents:)", expected: 0) {
                Benchmark.consume(GeometryB.Rectangle(halfExtents: half))
            }
            Self.record("Geometry.Orthotope.init(llx: Geometry.X, lly: Geometry.Y, urx: Geometry.X, ury: Geometry.Y)", expected: 0) {
                Benchmark.consume(GeometryB.Rectangle(llx: x, lly: y, urx: ux, ury: uy))
                Benchmark.consume(GeometryI.Rectangle(llx: ix, lly: iy, urx: iux, ury: iuy))
            }
            Self.record("Geometry.Orthotope.init(x: Geometry.X, y: Geometry.Y, width: Geometry.Width, height: Geometry.Height)", expected: 0) {
                Benchmark.consume(GeometryB.Rectangle(x: x, y: y, width: width, height: height))
                Benchmark.consume(GeometryI.Rectangle(x: ix, y: iy, width: iwidth, height: iheight))
            }
            Self.record("Geometry.Orthotope.init(_:)", expected: 0) { Benchmark.consume(GeometryB.Rectangle(tagged)) }
            Self.record("Geometry.Orthotope.validated()", expected: 0) {
                do { Benchmark.consume(try box.validated()) } catch {}
            }
            Self.record("Geometry.Orthotope.unit", expected: 0) { Benchmark.consume(GeometryB.Rectangle.unit) }
            Self.record("Geometry.Orthotope.map(_:)", expected: 0) { Benchmark.consume(box.map { $0 * 2 }) }
        }

        @Test
        func `Geometry orthotope changed by hand`() {
            typealias GeometryB = Geometry<Swift.Double, Swift.Int>
            let box = GeometryB.Rectangle(center: GeometryB.Point<2>([1.0, 2.0]), halfExtents: GeometryB.Size<2>([2.0, 3.0]))
            let point = GeometryB.Point<2>([1.5, 2.5])
            let x = GeometryB.X(0.5)
            let y = GeometryB.Y(0.5)
            let width = GeometryB.Width(0.5)
            let height = GeometryB.Height(0.5)
            let padding = GeometryB.Size<1>(0.25)
            let insets = GeometryB.Insets(all: 0.25)
            let factor = Scale<1, Swift.Double>(2.0)
            let fractions = Scale<2, Swift.Double>(x: 0.5, y: 0.5)
            let vector = GeometryB.Vector<2>([1.0, 1.0])
            let affine = GeometryB.Point<2>.cartesian
            Self.record("Geometry.Orthotope.contains(_: Geometry.Point<2>)", expected: 0) { Benchmark.consume(box.contains(point)) }
            Self.record("Geometry.Orthotope.clamped(maxWidth:)", expected: 0) { Benchmark.consume(box.clamped(maxWidth: width)) }
            Self.record("Geometry.Orthotope.clamped(maxHeight:)", expected: 0) {
                Benchmark.consume(box.clamped(maxHeight: height))
            }
            Self.record("Geometry.Orthotope.inset(dx:dy:)", expected: 0) { Benchmark.consume(box.inset(dx: width, dy: height)) }
            Self.record("Geometry.Orthotope.inset(by: Geometry.Size<1>)", expected: 0) {
                Benchmark.consume(box.inset(by: padding))
            }
            Self.record("Geometry.Orthotope.inset(by: Geometry.Insets)", expected: 0) {
                Benchmark.consume(box.inset(by: insets))
            }
            Self.record("Geometry.area(of: Orthotope<2>)", expected: 0) { Benchmark.consume(GeometryB.area(of: box)) }
            Self.record("Geometry.perimeter(of: Orthotope<2>)", expected: 0) { Benchmark.consume(GeometryB.perimeter(of: box)) }
            Self.record("Geometry.contains(_: Orthotope<2>, point: Point<2>)", expected: 0) {
                Benchmark.consume(GeometryB.contains(box, point: point))
            }
            Self.record("Geometry.contains(_: Orthotope<2>, _: Orthotope<2>)", expected: 0) {
                Benchmark.consume(GeometryB.contains(box, box))
            }
            Self.record("Geometry.intersects(_: Orthotope<2>, _: Orthotope<2>)", expected: 0) {
                Benchmark.consume(GeometryB.intersects(box, box))
            }
            Self.record("Geometry.intersection(_: Orthotope<2>, _: Orthotope<2>)", expected: 0) {
                Benchmark.consume(GeometryB.intersection(box, box))
            }
            Self.record("Geometry.Orthotope.scaled(by:)", expected: 0) { Benchmark.consume(box.scaled(by: factor)) }
            Self.record("Geometry.Orthotope.point(at:)", expected: 0) { Benchmark.consume(box.point(at: fractions)) }
            Self.record("Geometry.Orthotope.translated(by:using:)", expected: 0) {
                Benchmark.consume(box.translated(by: vector, using: affine))
            }
            Self.record("Geometry.Orthotope.translated(dx:dy:using:)", expected: 0) {
                Benchmark.consume(box.translated(dx: width, dy: height, using: affine))
            }
            Self.record("Geometry.Orthotope.with(llx:)", expected: 0) { Benchmark.consume(box.with(llx: x)) }
            Self.record("Geometry.Orthotope.with(lly:)", expected: 0) { Benchmark.consume(box.with(lly: y)) }
            Self.record("Geometry.Orthotope.with(urx:)", expected: 0) { Benchmark.consume(box.with(urx: x)) }
            Self.record("Geometry.Orthotope.with(ury:)", expected: 0) { Benchmark.consume(box.with(ury: y)) }
        }
    }
#endif
