#if Affine
    extension Geometry.Path {

        @usableFromInline
        struct Grid {

            @usableFromInline let x: Scalar
            @usableFromInline let y: Scalar
            @usableFromInline let step: Scalar

            @inlinable
            init?(_ rings: [[(x: Scalar, y: Scalar, smooth: Bool)]]) {
                var low = (x: Scalar.infinity, y: Scalar.infinity)
                var high = (x: -Scalar.infinity, y: -Scalar.infinity)
                for ring in rings {
                    for point in ring {
                        low = (Swift.min(low.x, point.x), Swift.min(low.y, point.y))
                        high = (Swift.max(high.x, point.x), Swift.max(high.y, point.y))
                    }
                }
                let reach = Swift.max(high.x / 2 - low.x / 2, high.y / 2 - low.y / 2)
                guard reach > 0 else { return nil }
                let step = Swift.max(reach.binade * Swift.max(Scalar.ulpOfOne * Scalar(16), 0x1p-39), .leastNonzeroMagnitude)
                func middle(_ low: Scalar, _ high: Scalar) -> Scalar {
                    let exact = low / 2 + high / 2
                    return exact - exact.remainder(dividingBy: step)
                }
                self.x = middle(low.x, high.x)
                self.y = middle(low.y, high.y)
                self.step = step
            }
        }
    }

    extension Geometry.Path.Grid {

        @inlinable
        func corner(_ point: (x: Scalar, y: Scalar, smooth: Bool)) -> Arrangement.Corner {
            Arrangement.Corner(node: Arrangement.Node(x: steps(point.x - x), y: steps(point.y - y)), smooth: point.smooth)
        }

        @inlinable
        func steps(_ distance: Scalar) -> Int64 { Int64((distance / step).rounded()) }

        @inlinable
        func point(_ corner: Arrangement.Corner) -> (x: Scalar, y: Scalar, smooth: Bool) {
            (x + Scalar(corner.node.x) * step, y + Scalar(corner.node.y) * step, corner.smooth)
        }
    }
#endif
