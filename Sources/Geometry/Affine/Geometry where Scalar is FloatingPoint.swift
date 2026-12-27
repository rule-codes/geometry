#if Affine
    import Point
    public import Tagged

    extension Geometry where Scalar: FloatingPoint {

        @inlinable
        static func unit(of reach: Scalar) -> Scalar? {
            guard reach > 0, reach.isFinite else { return nil }
            return reach.significand / reach
        }

        @inlinable
        static func centroid(
            from first: Point<2>,
            _ sides: ((_ start: Point<2>, _ end: Point<2>) -> Void) -> Void
        ) -> Point<2>? {
            let x = first.x.underlying
            let y = first.y.underlying
            var reach: Scalar = 0
            sides { start, _ in
                reach = max(reach, (start.x.underlying - x).magnitude, (start.y.underlying - y).magnitude)
            }
            guard let unit = unit(of: reach) else { return nil }

            var (area, cx, cy): (Scalar, Scalar, Scalar) = (0, 0, 0)
            sides { start, end in
                let xi = (start.x.underlying - x) * unit
                let yi = (start.y.underlying - y) * unit
                let xj = (end.x.underlying - x) * unit
                let yj = (end.y.underlying - y) * unit
                let cross = xi * yj - xj * yi
                area += cross
                cx += (xi + xj) * cross
                cy += (yi + yj) * cross
            }
            let size = reach * unit
            guard area.magnitude > .ulpOfOne * size * size else { return nil }

            let centre = Point<2>(x: X(x + cx / (3 * area) / unit), y: Y(y + cy / (3 * area) / unit))
            return centre.x.underlying.isFinite && centre.y.underlying.isFinite ? centre : nil
        }
    }
#endif
