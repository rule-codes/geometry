#if Affine
    public import Matrix
    public import Affine
    public import Displacement
    import Point
    import Vector
    public import Tagged
    public import Scale
    public import Angle
    import Trigonometry
    public import Space
    public import Linear
    public import Numeric
    public import Direction
    public import Magnitude
    public import Arc
    public import Ellipse
    public import Cardinal

    extension Ellipse.Arc where Point: Geometry.Planar, Length == Point.Component, Angular == Point.Component {

        @inlinable
        public init?(
            center: Point,
            semiaxes: Ellipse.Semiaxes,
            orientation: Angle.Radian.Value<Angular>,
            start: Angle.Radian.Value<Angular>,
            end: Angle.Radian.Value<Angular>
        ) {
            guard let ellipse = Ellipse(center: center, semiaxes: semiaxes, orientation: orientation) else { return nil }
            do {
                self.init(ellipse: ellipse, interval: try Angle.Sweep(start: start, amount: end - start))
            } catch {
                return nil
            }
        }

        @inlinable
        public var center: Point { ellipse.center }

        @inlinable
        public var semiaxes: Ellipse.Semiaxes { ellipse.semiaxes }

        @inlinable
        public func semiaxis(_ axis: Ellipse.Axis) -> Point.Plane.Length { ellipse.semiaxis(axis) }

        @inlinable
        public var orientation: Rotation<2, Angular> { ellipse.orientation }

        @inlinable
        public var start: Angle.Radian.Value<Angular> { interval.start }

        @inlinable
        public var end: Angle.Radian.Value<Angular> { interval.end }

        @inlinable
        public var sweep: Angle.Radian.Value<Angular> { interval.amount }
    }

    extension Ellipse.Arc where Point: Geometry.Planar, Length == Point.Component, Angular == Point.Component, Point.Component: AdditiveArithmetic & Comparable {

        @inlinable
        public var isCounterClockwise: Bool {
            sweep.underlying > .zero
        }
    }

    extension Ellipse.Arc where Point: Geometry.Planar, Length == Point.Component, Angular == Point.Component, Point.Component: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public var isFullEllipse: Bool {
            sweep.underlying.magnitude >= Angle.Radian.Value<Point.Component>.pi.two.underlying
        }
    }

    extension Ellipse.Arc where Point: Geometry.Planar, Length == Point.Component, Angular == Point.Component, Point.Component: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public func point(at t: Scale<1, Point.Component>) -> Point {
            let angle = start + t * sweep
            return pointAtAngle(angle)
        }

        @inlinable
        func pointAtAngle(_ angle: Angle.Radian.Value<Point.Component>) -> Point {
            let cosT = angle.cos
            let sinT = angle.sin

            let a = semiaxes.major.value
            let b = semiaxes.minor.value
            let x = a * cosT.value
            let y = b * sinT.value

            let cosR = orientation.angle.cos
            let sinR = orientation.angle.sin

            return Point(
                x: center.x + Point.Plane.Width.quantized(x * cosR.value - y * sinR.value),
                y: center.y + Point.Plane.Height.quantized(x * sinR.value + y * cosR.value)
            )
        }

        @inlinable
        public func tangent(at t: Scale<1, Point.Component>) -> Point.Plane.Vector<2> {
            let angle = start + t * sweep
            let cosT = angle.cos
            let sinT = angle.sin

            let a = semiaxes.major.value
            let b = semiaxes.minor.value
            let dx = -a * sinT.value
            let dy = b * cosT.value

            let cosR = orientation.angle.cos
            let sinR = orientation.angle.sin

            let sign: Point.Component = sweep.underlying >= 0 ? 1 : -1

            return Point.Plane.Vector(
                dx: Point.Plane.Dx.quantized(sign * (dx * cosR.value - dy * sinR.value)),
                dy: Point.Plane.Dy.quantized(sign * (dx * sinR.value + dy * cosR.value))
            )
        }
    }

    extension Ellipse.Arc where Point: Geometry.Planar, Length == Point.Component, Angular == Point.Component, Point.Component: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public func length(segments count: Cardinal = 100) -> Point.Plane.ArcLength {
            let segments = Int(bitPattern: count)
            guard segments > 0 else { return .zero }

            var total: Point.Plane.ArcLength = .zero
            var prev = point(at: 0)

            for i in 1...segments {
                let t = Scale<1, Point.Component>(Point.Component(i) / Point.Component(segments))
                let current = point(at: t)
                total += prev.distance(to: current)
                prev = current
            }

            return total
        }
    }

    extension Ellipse.Arc where Point: Geometry.Planar, Length == Point.Component, Angular == Point.Component, Point.Component: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public var boundingBox: Point.Plane.Rectangle {

            if isFullEllipse {
                return ellipse.boundingBox
            }

            let p0 = point(at: 0)
            let p1 = point(at: 1)

            var minX = min(p0.x.underlying, p1.x.underlying)
            var maxX = max(p0.x.underlying, p1.x.underlying)
            var minY = min(p0.y.underlying, p1.y.underlying)
            var maxY = max(p0.y.underlying, p1.y.underlying)

            let a = semiaxes.major.value
            let b = semiaxes.minor.value
            let phi = orientation.angle.underlying

            let tanPhi = Point.Component._tan(phi)
            let xExtremaAngle = Point.Component._atan2(-b * tanPhi, a)

            let yExtremaAngle = Point.Component._atan2(b, a * tanPhi)

            for baseAngle in [xExtremaAngle, xExtremaAngle + .pi, yExtremaAngle, yExtremaAngle + .pi] {
                if containsAngle(Angle.Radian.Value(_unchecked: baseAngle)) {
                    let pt = pointAtAngle(Angle.Radian.Value(_unchecked: baseAngle))
                    minX = min(minX, pt.x.underlying)
                    maxX = max(maxX, pt.x.underlying)
                    minY = min(minY, pt.y.underlying)
                    maxY = max(maxY, pt.y.underlying)
                }
            }

            return Point.Plane.Rectangle(
                llx: Point.Plane.X.quantized(minX),
                lly: Point.Plane.Y.quantized(minY),
                urx: Point.Plane.X.quantized(maxX),
                ury: Point.Plane.Y.quantized(maxY)
            )
        }

        @inlinable
        func containsAngle(_ angle: Angle.Radian.Value<Point.Component>) -> Bool {
            let a = angle.underlying
            let s = start.underlying
            let e = end.underlying
            let sweepVal = sweep.underlying

            let twoPi = Point.Component.pi * Point.Component(2)
            let normA = a - (a / twoPi).rounded(.down) * twoPi
            let normS = s - (s / twoPi).rounded(.down) * twoPi
            let normE = e - (e / twoPi).rounded(.down) * twoPi

            guard sweepVal >= 0 else {
                guard normS >= normE else { return normA <= normS || normA >= normE }
                return normA <= normS && normA >= normE
            }
            guard normS <= normE else { return normA >= normS || normA <= normE }
            return normA >= normS && normA <= normE
        }
    }

    extension Ellipse.Arc where Point: Geometry.Planar, Length == Point.Component, Angular == Point.Component, Point.Component: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public func contains(_ point: Point) -> Bool {

            let dx = point.x.underlying - center.x.underlying
            let dy = point.y.underlying - center.y.underlying

            let cosR = orientation.angle.cos.value
            let sinR = orientation.angle.sin.value
            let localX = dx * cosR + dy * sinR
            let localY = -dx * sinR + dy * cosR

            let a = semiaxes.major.value
            let b = semiaxes.minor.value
            let aSq: Point.Component = a * a
            let bSq: Point.Component = b * b
            let xTerm: Point.Component = (localX * localX) / aSq
            let yTerm: Point.Component = (localY * localY) / bSq
            let ellipseVal: Point.Component = xTerm + yTerm

            let tolerance: Point.Component = Point.Component.ulpOfOne * Point.Component(1000)
            guard (ellipseVal - Point.Component(1)).magnitude < tolerance else { return false }

            let pointAngle = Angle.Radian.Value(_unchecked: Point.Component._atan2(localY / b, localX / a))
            return containsAngle(pointAngle)
        }
    }

    extension Ellipse.Arc where Point: Geometry.Planar, Length == Point.Component, Angular == Point.Component, Point.Component: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public init?(
            from start: Point,
            to end: Point,
            rx: Point.Plane.Length,
            ry: Point.Plane.Length,
            xAxisOrientation: Angle.Radian.Value<Point.Component>,
            extent: Ellipse.Arc.Extent,
            direction: Direction::Direction
        ) {

            let x1 = start.x.underlying
            let y1 = start.y.underlying
            let x2 = end.x.underlying
            let y2 = end.y.underlying

            if x1 == x2 && y1 == y2 { return nil }

            var rxVal = rx.underlying.magnitude
            var ryVal = ry.underlying.magnitude

            if rxVal == 0 || ryVal == 0 { return nil }

            let phi = xAxisOrientation.underlying
            let cosPhi = Point.Component._cos(phi)
            let sinPhi = Point.Component._sin(phi)

            let dx = (x1 - x2) / 2
            let dy = (y1 - y2) / 2
            let x1Prime = cosPhi * dx + sinPhi * dy
            let y1Prime = -sinPhi * dx + cosPhi * dy

            let rxSqInit: Point.Component = rxVal * rxVal
            let rySqInit: Point.Component = ryVal * ryVal
            let lambdaX: Point.Component = (x1Prime * x1Prime) / rxSqInit
            let lambdaY: Point.Component = (y1Prime * y1Prime) / rySqInit
            let lambda: Point.Component = lambdaX + lambdaY
            if lambda > 1 {
                let sqrtLambda = Point.Component._sqrt(lambda)
                rxVal *= sqrtLambda
                ryVal *= sqrtLambda
            }

            let rxSq: Point.Component = rxVal * rxVal
            let rySq: Point.Component = ryVal * ryVal
            let x1PrimeSq: Point.Component = x1Prime * x1Prime
            let y1PrimeSq: Point.Component = y1Prime * y1Prime

            let sqNumerator: Point.Component = rxSq * rySq - rxSq * y1PrimeSq - rySq * x1PrimeSq
            let sqDenominator: Point.Component = rxSq * y1PrimeSq + rySq * x1PrimeSq
            var sq: Point.Component = sqNumerator / sqDenominator
            sq = max(0, sq)
            var sqrtVal: Point.Component = Point.Component._sqrt(sq)

            if (extent == .major) == (direction == .positive) {
                sqrtVal = -sqrtVal
            }

            let cxPrime: Point.Component = sqrtVal * rxVal * y1Prime / ryVal
            let cyPrime: Point.Component = -(sqrtVal * ryVal * x1Prime / rxVal)

            let midX = (x1 + x2) / 2
            let midY = (y1 + y2) / 2
            let cx = cosPhi * cxPrime - sinPhi * cyPrime + midX
            let cy = sinPhi * cxPrime + cosPhi * cyPrime + midY

            let ux: Point.Component = 1
            let uy: Point.Component = 0
            let vx = (x1Prime - cxPrime) / rxVal
            let vy = (y1Prime - cyPrime) / ryVal

            let startAngleVal = Self.angleBetween(ux: ux, uy: uy, vx: vx, vy: vy)

            let wx = (-x1Prime - cxPrime) / rxVal
            let wy = (-y1Prime - cyPrime) / ryVal

            var dTheta = Self.angleBetween(ux: vx, uy: vy, vx: wx, vy: wy)

            if direction == .negative && dTheta > 0 {
                dTheta -= Point.Component.pi * Point.Component(2)
            } else if direction == .positive && dTheta < 0 {
                dTheta += Point.Component.pi * Point.Component(2)
            }

            let endAngleVal: Point.Component = startAngleVal + dTheta
            let semiaxes: Ellipse.Semiaxes
            do {
                semiaxes = try Ellipse.Semiaxes(major: rxVal, minor: ryVal)
            } catch {
                return nil
            }
            self.init(
                center: Point(x: Point.Plane.X.quantized(cx), y: Point.Plane.Y.quantized(cy)),
                semiaxes: semiaxes,
                orientation: xAxisOrientation,
                start: Angle.Radian.Value(_unchecked: startAngleVal),
                end: Angle.Radian.Value(_unchecked: endAngleVal)
            )
        }

        @inlinable
        static func angleBetween(ux: Point.Component, uy: Point.Component, vx: Point.Component, vy: Point.Component) -> Point.Component {
            let dot = ux * vx + uy * vy
            let lenU = Point.Component._sqrt(ux * ux + uy * uy)
            let lenV = Point.Component._sqrt(vx * vx + vy * vy)
            var cosAngle = dot / (lenU * lenV)

            cosAngle = max(-1, min(1, cosAngle))
            let angle = Point.Component._acos(cosAngle)

            let cross = ux * vy - uy * vx
            return cross >= 0 ? angle : -angle
        }
    }

    extension Ellipse.Arc where Point: Geometry.Planar, Length == Point.Component, Angular == Point.Component, Point.Component: FloatingPoint {

        @inlinable
        public func translated<Failure: Swift::Error>(
            by vector: Point.Plane.Vector<2>,
            using relationship: Affine<Point, Displacement::Displacement<2, Point.Component>, Failure>
        ) throws(Failure) -> Self {
            Self(ellipse: try ellipse.translated(by: vector, using: relationship), interval: interval)
        }

        @inlinable
        public func scaled(by factor: Scale<1, Point.Component>) -> Self? {
            guard let scaled = ellipse.scaled(by: factor) else { return nil }
            return Self(ellipse: scaled, interval: interval)
        }

        @inlinable
        public init(_ arc: Arc<Point, Length, Angular>) {
            self.init(ellipse: Ellipse(center: arc.center, semiaxes: .init(radius: arc.radius)), interval: arc.interval)
        }
    }

    extension Ellipse.Arc where Point: Geometry.Planar, Length == Point.Component, Angular == Point.Component, Point.Component: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        public func transformed<Target>(
            by map: Matrix::Matrix<2, 3, Point.Component>,
            to space: Target.Type
        ) -> Geometry<Point.Component, Target>.Ellipse.Arc? {
            let frame = self.frame
            let axes = Matrix::Matrix<2, 2, Point.Component>(
                rows: [[frame.major.x, frame.minor.x], [frame.major.y, frame.minor.y]]
            )
            let image = map.linear.multiplied(by: axes)
            let e = (image[0, 0] + image[1, 1]) / 2
            let f = (image[0, 0] - image[1, 1]) / 2
            let g = (image[1, 0] + image[0, 1]) / 2
            let h = (image[1, 0] - image[0, 1]) / 2
            let q = (e * e + h * h).squareRoot()
            let r = (f * f + g * g).squareRoot()
            let first = Point.Component.atan2(g, f)
            let second = Point.Component.atan2(h, e)
            let inner = (second - first) / 2
            let outer = (second + first) / 2
            let minor = q - r
            let sense: Point.Component = minor < 0 ? -1 : 1
            let semiaxes: Ellipse<Geometry<Point.Component, Target>.Point<2>, Point.Component, Point.Component>.Semiaxes
            do {
                semiaxes = try .init(major: q + r, minor: minor.magnitude)
            } catch {
                return nil
            }
            return Geometry<Point.Component, Target>.Ellipse.Arc(
                center: center.planar.transformed(by: map, to: space),
                semiaxes: semiaxes,
                orientation: Angle.Radian.Value(_unchecked: outer),
                start: Angle.Radian.Value(_unchecked: sense * (start.underlying + inner)),
                end: Angle.Radian.Value(_unchecked: sense * (end.underlying + inner))
            )
        }

        @inlinable
        public func transformed(by map: Matrix::Matrix<2, 3, Point.Component>) -> Self? {
            transformed(by: map, to: Point.Frame.self)?.map(Point.init(planar:))
        }
    }

    extension Ellipse.Arc where Point: Geometry.Planar, Length == Point.Component, Angular == Point.Component, Point.Component: BinaryFloatingPoint & Numeric.Transcendental {

        @inlinable
        var frame: (center: (x: Point.Component, y: Point.Component), major: (x: Point.Component, y: Point.Component), minor: (x: Point.Component, y: Point.Component)) {
            let cosine = Point.Component.cos(orientation.angle.underlying)
            let sine = Point.Component.sin(orientation.angle.underlying)
            let a = semiaxes.major.value
            let b = semiaxes.minor.value
            return ((center.x.underlying, center.y.underlying), (a * cosine, a * sine), (-b * sine, b * cosine))
        }

        @inlinable
        var quarters: Int? {
            let sweep = self.sweep.underlying
            guard start.underlying.isFinite, end.underlying.isFinite, sweep.isFinite, sweep != 0
            else { return nil }
            let demand = (sweep.magnitude / (Point.Component.pi / 2)).rounded(.up)
            guard demand <= Point.Component(Point.Plane.arcBezierSegmentLimit) else { return nil }
            return Int(exactly: demand)
        }

        @inlinable
        func steps(tolerance: Point.Component) -> Int? {
            guard let quarters else { return nil }
            let radius = max(semiaxes.major.value, semiaxes.minor.value)
            guard tolerance < radius else { return quarters }
            let step = Point.Component(2) * Point.Component.acos(Point.Component(1) - tolerance / radius)
            let demand = (sweep.underlying.magnitude / step).rounded(.up)
            guard demand < 65536, let steps = Int(exactly: demand) else { return 65536 }
            return max(steps, quarters)
        }
    }

#endif
