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
                guard low.x < high.x, low.y < high.y else { return nil }
                let reach = Swift.max(high.x / 2 - low.x / 2, high.y / 2 - low.y / 2)
                guard reach > 0 else { return nil }
                let bits = Swift.min(Scalar.significandBitCount - 3, 40)
                let step = Swift.max(
                    Scalar(sign: .plus, exponent: reach.exponent + 1 - Scalar.Exponent(bits), significand: 1),
                    .leastNonzeroMagnitude
                )
                func middle(_ low: Scalar, _ high: Scalar) -> Scalar {
                    let exact = low / 2 + high / 2
                    let steps = (exact / step).rounded()
                    return steps.isFinite ? steps * step : exact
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
            Arrangement.Corner(
                node: Arrangement.Node(x: Int64(((point.x - x) / step).rounded()), y: Int64(((point.y - y) / step).rounded())),
                smooth: point.smooth
            )
        }

        @inlinable
        func point(_ corner: Arrangement.Corner) -> (x: Scalar, y: Scalar, smooth: Bool) {
            (x + Scalar(corner.node.x) * step, y + Scalar(corner.node.y) * step, corner.smooth)
        }
    }
#endif
