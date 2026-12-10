#if Affine
    public import Angle
    import Point
    import Scale

    public import Numeric

    extension Geometry.Path where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public func trimmed(to share: Scale<1, Scalar>) -> Self {
            let fraction: Scalar = Swift.min(Swift.max(share.value, 0), 1)
            return Self(
                subpaths: subpaths.map { subpath in
                    let total: Scalar = subpath.length().underlying
                    return subpath.prefix(length: Geometry.ArcLength.quantized(total * fraction))
                }
            )
        }
    }

    extension Geometry.Path where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public init(_ arc: Geometry.Arc) {
            self.init(subpaths: [Subpath(start: arc.point(at: 0), segments: [.arc(arc)], isClosed: false)])
        }

        @inlinable
        public init(sector arc: Geometry.Arc) {
            let turn: Scalar = 2 * Scalar.pi
            let sweep: Scalar = Swift.min(Swift.max(arc.sweep.underlying, -turn), turn)
            var held = arc
            do {
                held.interval = try Angle.Sweep(start: arc.start, amount: Angle.Radian.Value(_unchecked: sweep))
            } catch {}
            self.init(subpaths: [
                Subpath(
                    start: held.center,
                    segments: [.line(.init(start: held.center, end: held.point(at: 0))), .arc(held)],
                    isClosed: true
                )
            ])
        }
    }
#endif
