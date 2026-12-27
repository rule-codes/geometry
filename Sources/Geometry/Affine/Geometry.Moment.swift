#if Affine
    import Point
    public import Tagged

    extension Geometry where Scalar: FloatingPoint {

        @usableFromInline
        struct Moment {
            @usableFromInline let x: Scalar
            @usableFromInline let y: Scalar
            @usableFromInline let unit: Scalar
            @usableFromInline var square: Scalar = 0
            @usableFromInline var area: Scalar = 0
            @usableFromInline var alongX: Scalar = 0
            @usableFromInline var alongY: Scalar = 0

            @inlinable
            init(about corner: Point<2>, unit: Scalar = 1) {
                x = corner.x.underlying
                y = corner.y.underlying
                self.unit = unit
            }
        }
    }

    extension Geometry.Moment {

        @inlinable
        @inline(__always)
        mutating func add(_ start: Geometry.Point<2>, _ end: Geometry.Point<2>) {
            let xi = (start.x.underlying - x) * unit
            let yi = (start.y.underlying - y) * unit
            let xj = (end.x.underlying - x) * unit
            let yj = (end.y.underlying - y) * unit
            let cross = xi * yj - xj * yi
            square = max(square, xi * xi + yi * yi)
            area += cross
            alongX += (xi + xj) * cross
            alongY += (yi + yj) * cross
        }

        @inlinable
        @inline(__always)
        var centroid: Geometry.Point<2>? {
            guard area.magnitude > .ulpOfOne * square else { return nil }
            let factor = Scalar(1) / (Scalar(3) * area)
            let scale = 1 / unit
            let centre = (x: x + alongX * factor * scale, y: y + alongY * factor * scale)
            guard centre.x.isFinite, centre.y.isFinite else { return nil }
            return Geometry.Point(x: Geometry.X(centre.x), y: Geometry.Y(centre.y))
        }
    }
#endif
