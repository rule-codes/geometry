#if Affine
    import Angle
    import Point
    import Scale

    public import Numeric
    public import Cardinal

    extension Geometry.Path.Segment where Scalar: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        func length(bezierSegments: Cardinal) -> Scalar {
            switch self {
            case .line(let line): Geometry.length(of: line).underlying

            case .bezier(let bezier): bezier.length(segments: bezierSegments).underlying

            case .arc(let arc): arc.length.underlying

            case .ellipticalArc(let arc): arc.length(segments: bezierSegments).underlying
            }
        }

        @inlinable
        func prefix(length: Scalar, of whole: Scalar, bezierSegments: Cardinal) -> Self {
            let share: Scalar = whole > 0 ? length / whole : 0
            switch self {
            case .line(let line):
                return .line(Geometry.LineSegment(start: line.start, end: Geometry.point(on: line, at: Scale(share))))

            case .arc(let arc):
                var cut = arc
                do {
                    cut.interval = try Angle.Sweep(start: arc.start, amount: Scale(share) * arc.sweep)
                } catch {}
                return .arc(cut)

            case .bezier(let bezier):
                let parameter: Scalar = Self.parameter(reaching: length) { parameter in
                    bezier.split(at: Scale(parameter)).left.length(segments: bezierSegments).underlying
                }
                return .bezier(bezier.split(at: Scale(parameter)).left)

            case .ellipticalArc(let arc):
                func cut(_ parameter: Scalar) -> Geometry.Ellipse.Arc {
                    var cut = arc
                    do {
                        cut.interval = try Angle.Sweep(start: arc.start, amount: Scale(parameter) * arc.sweep)
                    } catch {}
                    return cut
                }
                let parameter: Scalar = Self.parameter(reaching: length) { parameter in
                    cut(parameter).length(segments: bezierSegments).underlying
                }
                return .ellipticalArc(cut(parameter))
            }
        }

        @inlinable
        static func parameter(reaching target: Scalar, _ length: (Scalar) -> Scalar) -> Scalar {
            var low: Scalar = 0
            var high: Scalar = 1
            let precision: Scalar = Scalar.ulpOfOne * 64
            while high - low > precision {
                let middle: Scalar = (low + high) / 2
                if length(middle) < target { low = middle } else { high = middle }
            }
            return (low + high) / 2
        }
    }
#endif
