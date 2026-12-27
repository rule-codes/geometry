#if Affine
    public import Magnitude
    public import Affine
    public import Displacement
    import Point
    public import Vector
    public import Tagged
    public import Scale
    public import Angle
    import Trigonometry

    public import Space
    public import Linear
    import Numeric

    extension Geometry {

        @frozen public struct Ngon<let N: Int> {

            public var vertices: InlineArray<N, Point<2>>

            @inlinable
            public init(_ vertices: consuming InlineArray<N, Point<2>>) {
                self.vertices = vertices
            }
        }
    }

    extension Geometry.Ngon: Sendable where Scalar: Sendable {}

    extension Geometry.Ngon: Equatable where Scalar: Equatable & Copyable {

        @inlinable
        public static func == (lhs: borrowing Self, rhs: borrowing Self) -> Bool {
            Vector::Vector(lhs.vertices) == Vector::Vector(rhs.vertices)
        }
    }

    extension Geometry.Ngon: Hashable where Scalar: Hashable {

        @inlinable
        public func hash(into hasher: inout Hasher) {
            Vector::Vector(vertices).hash(into: &hasher)
        }
    }

    #if !hasFeature(Embedded)
        extension Geometry.Ngon: Codable where Scalar: Codable {

            public init(from decoder: any Decoder) throws {
                self.init(try Vector::Vector<N, Geometry.Point<2>>(from: decoder).components)
            }

            public func encode(to encoder: any Encoder) throws {
                try Vector::Vector(vertices).encode(to: encoder)
            }
        }
    #endif

    extension Geometry {

        public typealias Quadrilateral = Ngon<4>

        public typealias Pentagon = Ngon<5>

        public typealias Hexagon = Ngon<6>
    }

    extension Geometry.Ngon {

        @inlinable
        public init?(vertices array: [Geometry.Point<2>]) {
            guard array.count == N, let first = array.first else { return nil }
            var vertices = InlineArray<N, Geometry.Point<2>>(repeating: first)
            for (i, vertex) in zip(vertices.indices, array) { vertices[i] = vertex }
            self.init(vertices)
        }
    }

    extension Geometry.Ngon {

        @inlinable
        public var vertexArray: [Geometry.Point<2>] {
            var result: [Geometry.Point<2>] = []
            result.reserveCapacity(N)
            for i in vertices.indices { result.append(vertices[i]) }
            return result
        }
    }

    extension Geometry.Ngon {

        @inlinable
        func sides(_ body: (_ start: Geometry.Point<2>, _ end: Geometry.Point<2>) -> Void) {
            guard !vertices.isEmpty else { return }
            let first = vertices[0]
            var start = first
            for i in vertices.indices where i > 0 {
                let end = vertices[i]
                body(start, end)
                start = end
            }
            body(start, first)
        }
    }

    extension Geometry.Ngon where Scalar: AdditiveArithmetic {

        @inlinable
        public var edges: Geometry.Edges<N> {
            var segments = Vector::Vector(vertices).map { Geometry.LineSegment(start: $0, end: $0) }.components
            guard !vertices.isEmpty else { return Geometry.Edges(segments) }
            var end = vertices[0]
            for i in segments.indices.reversed() {
                segments[i].end = end
                end = segments[i].start
            }
            return Geometry.Edges(segments)
        }
    }

    extension Geometry.Ngon where Scalar: SignedNumeric {

        @inlinable
        public var shoelace: Linear<Scalar, Space>.Area {

            let zeroX = Geometry.X.zero
            let zeroY = Geometry.Y.zero
            var sum: Linear<Scalar, Space>.Area = .zero
            sides { start, end in
                let xi = start.x - zeroX
                let yi = start.y - zeroY
                let xj = end.x - zeroX
                let yj = end.y - zeroY

                sum = sum + xi * yj - xj * yi
            }
            return sum
        }
    }

    extension Geometry.Ngon where Scalar: FloatingPoint {

        @inlinable
        public var signedArea: Linear<Scalar, Space>.Area {
            shoelace / Scale(2)
        }

        @inlinable
        public var area: Geometry.Area { Geometry.area(of: self) }

        @inlinable
        public var perimeter: Geometry.Perimeter { Geometry.perimeter(of: self) }
    }

    extension Geometry.Ngon where Scalar: FloatingPoint {

        @inlinable
        public var centroid: Geometry.Point<2>? { Geometry.centroid(of: self) }
    }

    extension Geometry.Ngon where Scalar: FloatingPoint {

        @_disfavoredOverload
        @inlinable
        public var boundingBox: Geometry.Rectangle? {
            vertices.isEmpty ? nil : bounds(from: vertices[0])
        }

        @inlinable
        func bounds(from first: Geometry.Point<2>) -> Geometry.Rectangle {
            var minX = first.x
            var maxX = first.x
            var minY = first.y
            var maxY = first.y

            for i in vertices.indices where i > 0 {
                minX = min(minX, vertices[i].x)
                maxX = max(maxX, vertices[i].x)
                minY = min(minY, vertices[i].y)
                maxY = max(maxY, vertices[i].y)
            }

            return Geometry.Rectangle(
                llx: minX,
                lly: minY,
                urx: maxX,
                ury: maxY
            )
        }
    }

    extension Geometry.Ngon where Scalar: SignedNumeric & Comparable {

        @inlinable
        public var isConvex: Bool {

            let zero: Linear<Scalar, Space>.Area = .zero
            var (turnsLeft, turnsRight) = (false, false)

            func turn(from one: Geometry.Vector<2>, to two: Geometry.Vector<2>) {
                let cross = one.dx * two.dy - one.dy * two.dx
                if cross > zero { turnsLeft = true }
                if cross < zero { turnsRight = true }
            }

            var first: Geometry.Vector<2>?
            var last: Geometry.Vector<2> = .zero
            sides { start, end in
                let side = Geometry.Vector<2>(dx: end.x - start.x, dy: end.y - start.y)
                if first == nil { first = side }
                turn(from: last, to: side)
                last = side
            }
            if let first { turn(from: last, to: first) }

            return !(turnsLeft && turnsRight)
        }
    }

    extension Geometry.Ngon where Scalar: SignedNumeric & Comparable {

        @inlinable
        public var isCounterClockwise: Bool {
            shoelace > .zero
        }

        @inlinable
        public var isClockwise: Bool {
            shoelace < .zero
        }

        @inlinable
        public var reversed: Self {
            var result = vertices
            for (i, j) in zip(vertices.indices, vertices.indices.reversed()) { result[i] = vertices[j] }
            return Self(result)
        }
    }

    extension Geometry.Ngon where Scalar: FloatingPoint {

        @inlinable
        public func contains(_ point: Geometry.Point<2>) -> Bool {

            var inside = false

            sides { vj, vi in
                if (vi.y > point.y) != (vj.y > point.y) {

                    let dx = (vj.x - vi.x).underlying
                    let dy = (vj.y - vi.y).underlying
                    let py = (point.y - vi.y).underlying
                    let xIntersect = vi.x.underlying + dx / dy * py
                    if point.x.underlying < xIntersect {
                        inside = !inside
                    }
                }
            }

            return inside
        }
    }

    extension Geometry.Ngon where Scalar: FloatingPoint {

        @inlinable
        public func translated<Failure: Swift::Error>(
            by vector: Geometry.Vector<2>,
            using relationship: Affine<Geometry.Point<2>, Displacement::Displacement<2, Scalar>, Failure>
        ) throws(Failure) -> Self {
            let offset = Displacement::Displacement<2, Scalar>(components: Vector::Vector(vector.components))
            var result = vertices
            for i in result.indices { result[i] = try relationship.translated(result[i], by: offset) }
            return Self(result)
        }

        @inlinable
        public func scaled(by factor: Scale<1, Scalar>) -> Self? {
            guard let center = centroid else { return nil }
            return scaled(by: factor, about: center)
        }

        @inlinable
        public func scaled(by factor: Scale<1, Scalar>, about point: Geometry.Point<2>) -> Self {
            var newVerts = vertices
            for i in newVerts.indices {
                let v = newVerts[i]

                let dx = factor * (v.x - point.x)
                let dy = factor * (v.y - point.y)
                newVerts[i] = Geometry.Point(x: point.x + dx, y: point.y + dy)
            }
            return Self(newVerts)
        }
    }

    extension Geometry.Ngon where Scalar == Double {

        @inlinable
        public static func regular(
            sideLength: Scalar,
            at center: Geometry.Point<2> = .zero
        ) -> Self {
            let piOverNValue: Scalar = Scalar.pi / Scalar(N)
            let piOverN = Angle.Radian.Value<Scalar>(_unchecked: piOverNValue)
            let circumradius = sideLength / (Scalar(2) * piOverN.sin.value)
            var verts = InlineArray<N, Geometry.Point<2>>(repeating: center)
            for i in verts.indices {
                let twoPi: Scalar = Scalar(2) * Scalar.pi
                let fraction: Scalar = Scalar(i) / Scalar(N)
                let angleValue: Scalar = twoPi * fraction
                let angle = Angle.Radian.Value<Scalar>(_unchecked: angleValue)
                let dx = Linear<Scalar, Space>.Dx.quantized(circumradius * angle.cos.value)
                let dy = Linear<Scalar, Space>.Dy.quantized(circumradius * angle.sin.value)
                verts[i] = Geometry.Point(x: center.x + dx, y: center.y + dy)
            }
            return Self(verts)
        }

        @inlinable
        public static func regular(
            circumradius: Scalar,
            at center: Geometry.Point<2> = .zero
        ) -> Self {
            var verts = InlineArray<N, Geometry.Point<2>>(repeating: center)
            for i in verts.indices {
                let twoPi: Scalar = Scalar(2) * Scalar.pi
                let fraction: Scalar = Scalar(i) / Scalar(N)
                let angleValue: Scalar = twoPi * fraction
                let angle = Angle.Radian.Value<Scalar>(_unchecked: angleValue)
                let dx = Linear<Scalar, Space>.Dx.quantized(circumradius * angle.cos.value)
                let dy = Linear<Scalar, Space>.Dy.quantized(circumradius * angle.sin.value)
                verts[i] = Geometry.Point(x: center.x + dx, y: center.y + dy)
            }
            return Self(verts)
        }

        @inlinable
        public static func regular(
            inradius: Scalar,
            at center: Geometry.Point<2> = .zero
        ) -> Self {
            let piOverNValue: Scalar = Scalar.pi / Scalar(N)
            let piOverN = Angle.Radian.Value<Scalar>(_unchecked: piOverNValue)
            let circumradius = inradius / piOverN.cos.value
            return regular(circumradius: circumradius, at: center)
        }
    }

    extension Geometry.Ngon where Scalar == Float {

        @inlinable
        public static func regular(
            sideLength: Scalar,
            at center: Geometry.Point<2> = .zero
        ) -> Self {
            let piOverNValue: Scalar = Scalar.pi / Scalar(N)
            let piOverN = Angle.Radian.Value<Scalar>(_unchecked: piOverNValue)
            let circumradius = sideLength / (Scalar(2) * piOverN.sin.value)
            var verts = InlineArray<N, Geometry.Point<2>>(repeating: center)
            for i in verts.indices {
                let twoPi: Scalar = Scalar(2) * Scalar.pi
                let fraction: Scalar = Scalar(i) / Scalar(N)
                let angleValue: Scalar = twoPi * fraction
                let angle = Angle.Radian.Value<Scalar>(_unchecked: angleValue)
                let dx = Linear<Scalar, Space>.Dx.quantized(circumradius * angle.cos.value)
                let dy = Linear<Scalar, Space>.Dy.quantized(circumradius * angle.sin.value)
                verts[i] = Geometry.Point(x: center.x + dx, y: center.y + dy)
            }
            return Self(verts)
        }

        @inlinable
        public static func regular(
            circumradius: Scalar,
            at center: Geometry.Point<2> = .zero
        ) -> Self {
            var verts = InlineArray<N, Geometry.Point<2>>(repeating: center)
            for i in verts.indices {
                let twoPi: Scalar = Scalar(2) * Scalar.pi
                let fraction: Scalar = Scalar(i) / Scalar(N)
                let angleValue: Scalar = twoPi * fraction
                let angle = Angle.Radian.Value<Scalar>(_unchecked: angleValue)
                let dx = Linear<Scalar, Space>.Dx.quantized(circumradius * angle.cos.value)
                let dy = Linear<Scalar, Space>.Dy.quantized(circumradius * angle.sin.value)
                verts[i] = Geometry.Point(x: center.x + dx, y: center.y + dy)
            }
            return Self(verts)
        }

        @inlinable
        public static func regular(
            inradius: Scalar,
            at center: Geometry.Point<2> = .zero
        ) -> Self {
            let piOverNValue: Scalar = Scalar.pi / Scalar(N)
            let piOverN = Angle.Radian.Value<Scalar>(_unchecked: piOverNValue)
            let circumradius = inradius / piOverN.cos.value
            return regular(circumradius: circumradius, at: center)
        }
    }

    extension Geometry where Scalar: FloatingPoint {

        @inlinable
        public static func area<let N: Int>(of ngon: Ngon<N>) -> Area {
            Area(ngon.signedArea.underlying.magnitude)
        }

        @inlinable
        public static func shoelace<let N: Int>(of ngon: Ngon<N>) -> Linear<Scalar, Space>.Area
        where Scalar: SignedNumeric {
            ngon.shoelace
        }

        @inlinable
        public static func perimeter<let N: Int>(of ngon: Ngon<N>) -> Perimeter {
            var sum: Distance = .zero
            ngon.sides { start, end in sum += start.distance(to: end) }
            return sum
        }

        @inlinable
        public static func centroid<let N: Int>(of ngon: Ngon<N>) -> Point<2>?
        where Scalar: SignedNumeric {
            guard !ngon.vertices.isEmpty else { return nil }
            let first = ngon.vertices[0]
            var moment = Moment(about: first)
            ngon.sides { start, end in moment.add(start, end) }
            if isOrdinary(moment.square) { return moment.centroid }

            let box = ngon.bounds(from: first)
            guard let unit = unit((box.width.underlying, box.height.underlying), (0, 0)) else { return nil }
            moment = Moment(about: first, unit: unit)
            ngon.sides { start, end in moment.add(start, end) }
            return moment.centroid
        }
    }

    extension Geometry.Ngon {

        @inlinable
        public var polygon: Geometry.Polygon? {
            do {
                return try Geometry.Polygon(vertices: vertexArray)
            } catch {
                return nil
            }
        }
    }

    extension Geometry.Ngon {

        @inlinable
        public init<U, E: Swift::Error>(
            _ other: borrowing Geometry<U, Space>.Ngon<N>,
            _ transform: (U) throws(E) -> Scalar
        ) throws(E) {
            self.init(
                try Vector::Vector(other.vertices)
                    .map { vertex throws(E) in try Geometry.Point<2>(vertex, transform) }
                    .components
            )
        }

        @inlinable
        public func map<Result, E: Swift::Error>(
            _ transform: (Scalar) throws(E) -> Result
        ) throws(E) -> Geometry<Result, Space>.Ngon<N> {
            try Geometry<Result, Space>.Ngon<N>(self, transform)
        }
    }

    extension Geometry.Ngon where N == 4 {

        @inlinable
        public var a: Geometry.Point<2> {
            get { vertices[0] }
            set { vertices[0] = newValue }
        }

        @inlinable
        public var b: Geometry.Point<2> {
            get { vertices[1] }
            set { vertices[1] = newValue }
        }

        @inlinable
        public var c: Geometry.Point<2> {
            get { vertices[2] }
            set { vertices[2] = newValue }
        }

        @inlinable
        public var d: Geometry.Point<2> {
            get { vertices[3] }
            set { vertices[3] = newValue }
        }

        @inlinable
        public init(
            a: Geometry.Point<2>,
            b: Geometry.Point<2>,
            c: Geometry.Point<2>,
            d: Geometry.Point<2>
        ) {
            self.init([a, b, c, d])
        }
    }

    extension Geometry.Ngon where N == 4, Scalar: AdditiveArithmetic {

        @inlinable
        public var diagonals: (ac: Geometry.LineSegment, bd: Geometry.LineSegment) {
            (
                Geometry.LineSegment(start: vertices[0], end: vertices[2]),
                Geometry.LineSegment(start: vertices[1], end: vertices[3])
            )
        }
    }

    extension Geometry.Ngon where N == 4 {

        @inlinable
        public var triangles: (Geometry.Ngon<3>, Geometry.Ngon<3>) {
            (
                Geometry.Ngon<3>(a: vertices[0], b: vertices[1], c: vertices[2]),
                Geometry.Ngon<3>(a: vertices[0], b: vertices[2], c: vertices[3])
            )
        }
    }

    extension Geometry.Ngon where N == 3 {

        @inlinable
        public var a: Geometry.Point<2> {
            get { vertices[0] }
            set { vertices[0] = newValue }
        }

        @inlinable
        public var b: Geometry.Point<2> {
            get { vertices[1] }
            set { vertices[1] = newValue }
        }

        @inlinable
        public var c: Geometry.Point<2> {
            get { vertices[2] }
            set { vertices[2] = newValue }
        }

        @inlinable
        public init(
            a: consuming Geometry.Point<2>,
            b: consuming Geometry.Point<2>,
            c: consuming Geometry.Point<2>
        ) {
            self.init([a, b, c])
        }
    }

    extension Geometry.Ngon where N == 3, Scalar: FloatingPoint {

        @inlinable
        public var sideLengths: (ab: Geometry.Distance, bc: Geometry.Distance, ca: Geometry.Distance) {
            (
                vertices[0].distance(to: vertices[1]),
                vertices[1].distance(to: vertices[2]),
                vertices[2].distance(to: vertices[0])
            )
        }
    }

    extension Geometry.Ngon where N == 3, Scalar: FloatingPoint & Magnitude::Magnitude.Scalar {

        @inlinable
        public var incircle: Geometry.Circle? { Geometry.Circle.incircle(of: self) }

        @inlinable
        public var circumcircle: Geometry.Circle? { Geometry.Circle.circumcircle(of: self) }
    }

    extension Geometry.Ngon where N == 3, Scalar: FloatingPoint & Magnitude::Magnitude.Scalar {

        @inlinable
        public var orthocenter: Geometry.Point<2>? {

            guard let cc = circumcircle else { return nil }

            let ax = vertices[0].x.underlying
            let ay = vertices[0].y.underlying
            let bx = vertices[1].x.underlying
            let by = vertices[1].y.underlying
            let cx = vertices[2].x.underlying
            let cy = vertices[2].y.underlying
            let ccx = cc.center.x.underlying
            let ccy = cc.center.y.underlying

            let ox = ax + bx + cx - Scalar(2) * ccx
            let oy = ay + by + cy - Scalar(2) * ccy

            return Geometry.Point(x: Geometry.X(ox), y: Geometry.Y(oy))
        }
    }

    extension Geometry.Ngon where N == 3, Scalar == Double {

        @inlinable
        public var angles: (atA: Angle.Radian.Value<Scalar>, atB: Angle.Radian.Value<Scalar>, atC: Angle.Radian.Value<Scalar>) {

            let sides = sideLengths
            let ab = sides.ab.underlying
            let bc = sides.bc.underlying
            let ca = sides.ca.underlying

            let abSq = ab * ab
            let bcSq = bc * bc
            let caSq = ca * ca

            let cosANum = caSq + abSq - bcSq
            let cosADen = 2 * ca * ab
            let cosA = cosANum / cosADen

            let cosBNum = abSq + bcSq - caSq
            let cosBDen = 2 * ab * bc
            let cosB = cosBNum / cosBDen

            let cosCNum = bcSq + caSq - abSq
            let cosCDen = 2 * bc * ca
            let cosC = cosCNum / cosCDen

            return (
                Angle.Radian.Value.acos(Scale<1, Scalar>(cosA)),
                Angle.Radian.Value.acos(Scale<1, Scalar>(cosB)),
                Angle.Radian.Value.acos(Scale<1, Scalar>(cosC))
            )
        }
    }

    extension Geometry.Ngon where N == 3, Scalar == Float {

        @inlinable
        public var angles: (atA: Angle.Radian.Value<Scalar>, atB: Angle.Radian.Value<Scalar>, atC: Angle.Radian.Value<Scalar>) {

            let sides = sideLengths
            let ab = sides.ab.underlying
            let bc = sides.bc.underlying
            let ca = sides.ca.underlying

            let abSq = ab * ab
            let bcSq = bc * bc
            let caSq = ca * ca

            let cosANum = caSq + abSq - bcSq
            let cosADen: Float = 2 * ca * ab
            let cosA = cosANum / cosADen

            let cosBNum = abSq + bcSq - caSq
            let cosBDen: Float = 2 * ab * bc
            let cosB = cosBNum / cosBDen

            let cosCNum = bcSq + caSq - abSq
            let cosCDen: Float = 2 * bc * ca
            let cosC = cosCNum / cosCDen

            return (
                Angle.Radian.Value.acos(Scale<1, Scalar>(cosA)),
                Angle.Radian.Value.acos(Scale<1, Scalar>(cosB)),
                Angle.Radian.Value.acos(Scale<1, Scalar>(cosC))
            )
        }
    }

    extension Geometry.Ngon where N == 3, Scalar: FloatingPoint {

        @inlinable
        public func barycentric(_ point: Geometry.Point<2>) -> (u: Scalar, v: Scalar, w: Scalar)? {
            let a = vertices[0]
            return Self.barycentric(
                ac: ((vertices[2].x - a.x).underlying, (vertices[2].y - a.y).underlying),
                ab: ((vertices[1].x - a.x).underlying, (vertices[1].y - a.y).underlying),
                ap: ((point.x - a.x).underlying, (point.y - a.y).underlying)
            )
        }

        @inlinable
        static func barycentric(
            ac v0: (x: Scalar, y: Scalar),
            ab v1: (x: Scalar, y: Scalar),
            ap v2: (x: Scalar, y: Scalar)
        ) -> (u: Scalar, v: Scalar, w: Scalar)? {
            let dot00: Scalar = v0.x * v0.x + v0.y * v0.y
            let dot01: Scalar = v0.x * v1.x + v0.y * v1.y
            let dot02: Scalar = v0.x * v2.x + v0.y * v2.y
            let dot11: Scalar = v1.x * v1.x + v1.y * v1.y
            let dot12: Scalar = v1.x * v2.x + v1.y * v2.y

            let square: Scalar = max(dot00, dot11)
            guard Geometry.isOrdinary(square) else {
                guard let unit = Geometry.unit(v0, v1), unit != 1 else { return nil }
                return barycentric(ac: (v0.x * unit, v0.y * unit), ab: (v1.x * unit, v1.y * unit), ap: (v2.x * unit, v2.y * unit))
            }
            let denom: Scalar = dot00 * dot11 - dot01 * dot01
            guard denom > .ulpOfOne * square * square else { return nil }

            let one: Scalar = Scalar(1)
            let invDenom: Scalar = one / denom
            let w: Scalar = (dot11 * dot02 - dot01 * dot12) * invDenom
            let v: Scalar = (dot00 * dot12 - dot01 * dot02) * invDenom
            let u: Scalar = one - v - w
            guard u.isFinite else { return nil }

            return (u, v, w)
        }

        @inlinable
        public func point(u: Scalar, v: Scalar, w: Scalar) -> Geometry.Point<2> {

            let vScale = Scale<1, Scalar>(v)
            let wScale = Scale<1, Scalar>(w)
            let abDeltaX = vertices[1].x - vertices[0].x
            let abDeltaY = vertices[1].y - vertices[0].y
            let acDeltaX = vertices[2].x - vertices[0].x
            let acDeltaY = vertices[2].y - vertices[0].y
            return Geometry.Point(
                x: vertices[0].x + vScale * abDeltaX + wScale * acDeltaX,
                y: vertices[0].y + vScale * abDeltaY + wScale * acDeltaY
            )
        }
    }

    extension Geometry.Ngon where N == 3, Scalar: FloatingPoint {

        @inlinable
        public func contains(_ point: Geometry.Point<2>, boundary: Geometry.Boundary) -> Bool {
            guard let bary = barycentric(point) else { return false }
            let zero: Scalar = Scalar(0)
            switch boundary {
            case .included: return bary.u >= zero && bary.v >= zero && bary.w >= zero
            case .excluded: return bary.u > zero && bary.v > zero && bary.w > zero
            }
        }
    }

    extension Geometry.Ngon where N == 3, Scalar: FloatingPoint {

        @inlinable
        public static func right(
            base: Scalar,
            height: Scalar,
            at origin: Geometry.Point<2> = .zero
        ) -> Self {
            Self(
                a: origin,
                b: Geometry.Point(x: origin.x + Linear<Scalar, Space>.Dx(base), y: origin.y),
                c: Geometry.Point(x: origin.x, y: origin.y + Linear<Scalar, Space>.Dy(height))
            )
        }

        @inlinable
        public static func equilateral(
            sideLength: Scalar,
            at origin: Geometry.Point<2> = .zero
        ) -> Self {
            let half = sideLength / Scalar(2)

            let h = sideLength * Scalar(3).squareRoot() / Scalar(2)
            return Self(
                a: origin,
                b: Geometry.Point(x: origin.x + Linear<Scalar, Space>.Dx(sideLength), y: origin.y),
                c: Geometry.Point(
                    x: origin.x + Linear<Scalar, Space>.Dx(half),
                    y: origin.y + Linear<Scalar, Space>.Dy(h)
                )
            )
        }

        @inlinable
        public static func isosceles(
            base: Scalar,
            leg: Scalar,
            at origin: Geometry.Point<2> = .zero
        ) -> Self? {

            let half = base / Scalar(2)
            let hSquared = leg * leg - half * half
            guard hSquared >= Scalar(0) else { return nil }
            let h = hSquared.squareRoot()
            return Self(
                a: origin,
                b: Geometry.Point(x: origin.x + Linear<Scalar, Space>.Dx(base), y: origin.y),
                c: Geometry.Point(
                    x: origin.x + Linear<Scalar, Space>.Dx(half),
                    y: origin.y + Linear<Scalar, Space>.Dy(h)
                )
            )
        }
    }

    extension Geometry.Ngon where N == 3, Scalar: FloatingPoint {

        @inlinable
        public var boundingBox: Geometry.Rectangle { bounds(from: vertices[0]) }

        @inlinable
        public var centroid: Geometry.Point<2> {

            let oneThird = Scale<1, Scalar>(1 / Scalar(3))
            let dx = (vertices[1].x - vertices[0].x) + (vertices[2].x - vertices[0].x)
            let dy = (vertices[1].y - vertices[0].y) + (vertices[2].y - vertices[0].y)
            return Geometry.Point(x: vertices[0].x + oneThird * dx, y: vertices[0].y + oneThird * dy)
        }

        @inlinable
        public func scaled(by factor: Scale<1, Scalar>) -> Self {
            scaled(by: factor, about: centroid)
        }
    }

    extension Geometry {

        public typealias Triangle = Ngon<3>
    }

#endif
