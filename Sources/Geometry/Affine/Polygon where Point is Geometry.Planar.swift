#if Affine
    public import Affine
    public import Displacement
    import Point
    public import Vector
    public import Tagged
    public import Scale
    import Angle
    import Direction
    import Trigonometry
    public import Space
    public import Linear
    public import Polygon
    public import Segment

    extension Polygon where Point: Geometry.Planar {

        @inlinable
        func sides(_ body: (_ start: Point, _ end: Point) -> Void) {
            var start = first
            for end in vertices.dropFirst() {
                body(start, end)
                start = end
            }
            body(start, first)
        }
    }

    extension Polygon where Point: Geometry.Planar, Point.Component: SignedNumeric {

        @inlinable
        public var shoelace: Linear<Point.Component, Point.Frame>.Area {
            let zeroX = Point.Plane.X.zero
            let zeroY = Point.Plane.Y.zero
            var sum: Linear<Point.Component, Point.Frame>.Area = Tagged(_unchecked: .zero)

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

    extension Polygon where Point: Geometry.Planar, Point.Component: FloatingPoint {

        @inlinable
        public var area: Point.Plane.Area {
            let signedArea = shoelace.underlying
            return Point.Plane.Area(_unchecked: (signedArea < 0 ? -signedArea : signedArea) / 2)
        }

        @inlinable
        public var perimeter: Point.Plane.Perimeter {
            var sum: Point.Plane.Length = .zero
            sides { start, end in sum += start.planar.distance(to: end.planar) }
            return sum
        }
    }

    extension Polygon where Point: Geometry.Planar, Point.Component: FloatingPoint {

        @inlinable
        public var centroid: Point? {
            let a = shoelace.underlying
            guard a.magnitude > .ulpOfOne else { return nil }

            var cx: Point.Component = .zero
            var cy: Point.Component = .zero

            sides { start, end in
                let xi = start.x.underlying
                let yi = start.y.underlying
                let xj = end.x.underlying
                let yj = end.y.underlying

                let cross = xi * yj - xj * yi

                cx += (xi + xj) * cross
                cy += (yi + yj) * cross
            }

            let factor: Point.Component = 1 / (3 * a)
            return Point(x: Point.Plane.X(_unchecked: cx * factor), y: Point.Plane.Y(_unchecked: cy * factor))
        }
    }

    extension Polygon where Point: Geometry.Planar, Point.Component: FloatingPoint {

        @inlinable
        public var boundingBox: Point.Plane.Rectangle {
            let first = first

            var minX = first.x.underlying
            var maxX = first.x.underlying
            var minY = first.y.underlying
            var maxY = first.y.underlying

            for vertex in vertices.dropFirst() {
                minX = min(minX, vertex.x.underlying)
                maxX = max(maxX, vertex.x.underlying)
                minY = min(minY, vertex.y.underlying)
                maxY = max(maxY, vertex.y.underlying)
            }

            return Point.Plane.Rectangle(
                llx: Point.Plane.X(_unchecked: minX),
                lly: Point.Plane.Y(_unchecked: minY),
                urx: Point.Plane.X(_unchecked: maxX),
                ury: Point.Plane.Y(_unchecked: maxY)
            )
        }
    }

    extension Polygon where Point: Geometry.Planar, Point.Component: SignedNumeric & Comparable {

        @inlinable
        public var isConvex: Bool {
            var sign: Linear<Point.Component, Point.Frame>.Area?
            let zero: Linear<Point.Component, Point.Frame>.Area = Tagged(_unchecked: .zero)

            for i in vertices.indices {
                let j = (i + 1) % vertices.count
                let k = (i + 2) % vertices.count

                let v1x = vertices[j].x - vertices[i].x
                let v1y = vertices[j].y - vertices[i].y
                let v2x = vertices[k].x - vertices[j].x
                let v2y = vertices[k].y - vertices[j].y

                let cross = v1x * v2y - v1y * v2x

                if let existingSign = sign {
                    if cross > zero && existingSign < zero { return false }
                    if cross < zero && existingSign > zero { return false }
                } else if cross != zero {
                    sign = cross
                }
            }

            return true
        }
    }

    extension Polygon where Point: Geometry.Planar, Point.Component: SignedNumeric & Comparable {

        @inlinable
        public var isCounterClockwise: Bool {
            shoelace > Tagged(_unchecked: .zero)
        }

        @inlinable
        public var isClockwise: Bool {
            shoelace < Tagged(_unchecked: .zero)
        }
    }

    extension Polygon where Point: Geometry.Planar, Point.Component: FloatingPoint {

        @inlinable
        public func contains(_ point: Point) -> Bool {
            var inside = false
            sides { vj, vi in
                if (vi.y.underlying > point.y.underlying) != (vj.y.underlying > point.y.underlying) {
                    let slope =
                        (vj.x.underlying - vi.x.underlying) / (vj.y.underlying - vi.y.underlying)
                    let xIntersect = vi.x.underlying + slope * (point.y.underlying - vi.y.underlying)
                    if point.x.underlying < xIntersect {
                        inside = !inside
                    }
                }
            }

            return inside
        }

        @inlinable
        public func isOnBoundary(_ point: Point) -> Bool {
            let threshold = Point.Plane.Distance(_unchecked: .ulpOfOne * 100)
            for index in vertices.indices {
                let start = vertices[index].planar
                let next = (index + 1) % vertices.count
                let end = vertices[next].planar
                if Point.Plane.distance(from: Point.Plane.LineSegment(start: start, end: end), to: point.planar) < threshold {
                    return true
                }
            }
            return false
        }
    }

    extension Polygon where Point: Geometry.Planar, Point.Component: FloatingPoint {

        @inlinable
        public func translated<Failure: Swift::Error>(
            by vector: Point.Plane.Vector<2>,
            using relationship: Affine<Point.Plane.Point<2>, Displacement::Displacement<2, Point.Component>, Failure>
        ) throws(Failure) -> Self {
            let offset = Displacement::Displacement<2, Point.Component>(components: Vector::Vector(vector.components))
            return try map { (point: Point) throws(Failure) -> Point in
                Point(planar: try relationship.translated(point.planar, by: offset))
            }
        }

        @inlinable
        public func scaled(by factor: Scale<1, Point.Component>) -> Self? {
            guard let center = centroid else { return nil }
            return scaled(by: factor, about: center)
        }

        @inlinable
        public func scaled(by factor: Scale<1, Point.Component>, about point: Point) -> Self {
            map { v in
                Point(
                    x: point.x + factor * (v.x - point.x),
                    y: point.y + factor * (v.y - point.y)
                )
            }
        }
    }

    extension Polygon where Point: Geometry.Planar, Point.Component: FloatingPoint {

        @inlinable
        public func triangulate() -> [Point.Plane.Triangle]? {
            var remaining = vertices.map { $0.planar }
            let count = remaining.count
            if count == 3 {
                return [Point.Plane.Triangle(a: remaining[0], b: remaining[1], c: remaining[2])]
            }

            for i in remaining.indices {
                let next = (i + 1) % remaining.count
                let side = Point.Plane.LineSegment(start: remaining[i], end: remaining[next])
                for j in remaining.indices where j > i + 1 {
                    let end = j + 1 < remaining.count ? remaining[j + 1] : first.planar
                    if i == 0 && j == remaining.indices.last { continue }
                    let other = Point.Plane.LineSegment(start: remaining[j], end: end)
                    if Point.Plane.intersects(side, other) { return nil }
                }
            }

            if isClockwise { remaining.reverse() }
            var triangles: [Point.Plane.Triangle] = []
            triangles.reserveCapacity(count - 2)

            while true {
                if remaining.count == 3 {
                    triangles.append(Point.Plane.Triangle(a: remaining[0], b: remaining[1], c: remaining[2]))
                    return triangles
                }
                var earFound = false

                for i in remaining.indices {
                    let prev = (i + remaining.count - 1) % remaining.count
                    let next = (i + 1) % remaining.count

                    let a = remaining[prev]
                    let b = remaining[i]
                    let c = remaining[next]

                    let cross = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)

                    guard cross > Tagged(_unchecked: Point.Component(0)) else { continue }

                    let triangle = Point.Plane.Triangle(a: a, b: b, c: c)
                    var isEar = true

                    for j in remaining.indices {
                        if j == prev || j == i || j == next { continue }
                        if triangle.contains(remaining[j]) {
                            isEar = false
                            break
                        }
                    }

                    if isEar {
                        triangles.append(triangle)
                        remaining.remove(at: i)
                        earFound = true
                        break
                    }
                }

                if !earFound { return nil }
            }
        }
    }

#endif
