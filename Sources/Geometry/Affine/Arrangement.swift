#if Affine

    @usableFromInline
    struct Arrangement {

        var nodes: [Node] = []
        var rings: [(places: Range<Int>, turns: SIMD2<Int>)] = []
        var smooth: [Node] = []

        @usableFromInline
        init() {}
    }

    extension Arrangement {

        @usableFromInline
        mutating func reserve(_ count: Int) {
            nodes.reserveCapacity(count)
        }

        @usableFromInline
        mutating func add(_ corner: Corner) {
            nodes.append(corner.node)
            if corner.smooth { smooth.append(corner.node) }
        }

        @usableFromInline
        mutating func close(layer: Int) {
            let start = rings.last?.places.upperBound ?? 0
            rings.append((start..<nodes.endIndex, layer == 0 ? SIMD2(1, 0) : SIMD2(0, 1)))
        }

        @usableFromInline
        mutating func loops<Failure: Swift::Error>(
            where filled: (SIMD2<Int>) -> Bool,
            check: () throws(Failure) -> Void
        ) throws(Failure) -> [[Corner]] {
            var places = Self.distinct(nodes)
            if Self.crowded(places) {
                merge()
                places = Self.distinct(nodes)
            }
            var strands: [Strand] = []
            strands.reserveCapacity(nodes.count)
            var isIdle = false
            for ring in rings {
                let count = strands.count
                let around = nodes[ring.places]
                var previous = around.last
                for node in around {
                    if let previous, node != previous {
                        let turns = previous < node ? ring.turns : .zero &- ring.turns
                        strands.append(Strand(low: min(previous, node), high: max(previous, node), turns: turns))
                    }
                    previous = node
                }
                if strands.count == count { isIdle = true }
            }
            if isIdle {
                var ends: [Node] = []
                ends.reserveCapacity(2 &* strands.count)
                for strand in strands {
                    ends.append(strand.low)
                    ends.append(strand.high)
                }
                places = Self.distinct(ends)
            }
            let (edges, stops) = try Self.noded(strands, through: places, check)
            let sides = try Self.boundary(of: edges, through: stops, where: filled, check: check)
            var rounded = Self.distinct(smooth).map { (node: $0, degree: 0) }
            if !rounded.isEmpty {
                for edge in edges {
                    Self.count(edge.low, in: &rounded)
                    Self.count(edge.high, in: &rounded)
                }
            }
            return Self.rings(sides).map { ring in
                ring.map { node in
                    Corner(node: node, smooth: !rounded.isEmpty && Self.isPassed(node, in: rounded))
                }
            }
        }
    }

    extension Arrangement {

        static func crowded(_ places: [Node]) -> Bool {
            for index in places.indices {
                let node = places[index]
                if index + 1 < places.endIndex, places[index + 1].x == node.x, places[index + 1].y &- node.y <= 1 { return true }
                let beside = Node(x: node.x &+ 1, y: node.y &- 1)
                if let near = Self.rest(of: places, from: { !($0 < beside) }).first, near.x == beside.x, near.y <= node.y &+ 1 { return true }
            }
            return false
        }

        mutating func merge() {
            var held: [Node: Node] = [:]
            var moved: [Node: Node] = [:]
            func hold(_ node: Node) -> Node {
                if let known = moved[node] { return known }
                let (column, row) = (node.x >> 1, node.y >> 1)
                let (beside, over) = (node.x & 1 == 0 ? column &- 1 : column &+ 1, node.y & 1 == 0 ? row &- 1 : row &+ 1)
                for cell in [Node(x: column, y: row), Node(x: beside, y: row), Node(x: column, y: over), Node(x: beside, y: over)] {
                    guard let near = held[cell], (near.x &- node.x).magnitude <= 1, (near.y &- node.y).magnitude <= 1 else { continue }
                    if near != node { moved[node] = near }
                    return near
                }
                held[Node(x: column, y: row)] = node
                return node
            }
            for ring in rings {
                _ = nodes[ring.places].last.map(hold)
                for index in ring.places { nodes[index] = hold(nodes[index]) }
            }
            for index in smooth.indices { smooth[index] = hold(smooth[index]) }
        }

        static func crossing(_ one: Strand, _ two: Strand) -> Node? {
            let (first, second) = (one.run, two.run)
            let low = first.cross(two.low - one.low)
            let high = first.cross(two.high - one.low)
            guard (low < 0 && high > 0) || (low > 0 && high < 0) else { return nil }
            let start = second.cross(one.low - two.low)
            let end = second.cross(one.high - two.low)
            let whole = start > 0 ? start &- end : end &- start
            guard (start < 0 && end > 0) || (start > 0 && end < 0) else { return nil }
            let part = start > 0 ? start : 0 &- start
            func along(_ length: Int64) -> Int64 {
                let (quotient, remainder) = (2 &* part &* Int128(length) &+ whole).quotientAndRemainder(dividingBy: 2 &* whole)
                return Int64(truncatingIfNeeded: remainder < 0 ? quotient &- 1 : quotient)
            }
            return Node(x: one.low.x &+ along(first.x), y: one.low.y &+ along(first.y))
        }

        static func passes(_ edge: Strand, _ node: Node) -> Bool {
            guard min(edge.low.y, edge.high.y) <= node.y, max(edge.low.y, edge.high.y) >= node.y else { return false }
            let start = Node(x: 2 &* edge.low.x, y: 2 &* edge.low.y)
            let end = Node(x: 2 &* edge.high.x, y: 2 &* edge.high.y)
            let (left, right) = (2 &* node.x &- 1, 2 &* node.x &+ 1)
            let (bottom, top) = (2 &* node.y &- 1, 2 &* node.y &+ 1)
            let run = end - start
            func side(_ x: Int64, _ y: Int64) -> Int128 { run.cross(Node(x: x, y: y) - start) }
            return run.y >= 0 ? side(left, top) > 0 && side(right, bottom) < 0 : side(right, top) > 0 && side(left, bottom) <= 0
        }

        static func noded<Failure: Swift::Error>(
            _ unsorted: [Strand],
            through places: [Node],
            _ check: () throws(Failure) -> Void
        ) throws(Failure) -> (edges: [Strand], nodes: [Node]) {
            let strands = unsorted.sorted { $0.low < $1.low }
            var crossings: [Node] = []
            var active: [Strand] = []
            active.reserveCapacity(strands.count)
            for strand in strands {
                try check()
                active.removeAll { $0.high.x < strand.low.x }
                let (bottom, top) = (min(strand.low.y, strand.high.y), max(strand.low.y, strand.high.y))
                for other in active where min(other.low.y, other.high.y) <= top && max(other.low.y, other.high.y) >= bottom {
                    if let node = Self.crossing(strand, other) { crossings.append(node) }
                }
                active.append(strand)
            }
            let nodes = crossings.isEmpty ? places : Self.distinct(places + crossings)

            var pieces: [Strand] = []
            pieces.reserveCapacity(strands.count)
            var stops: [Node] = []
            for strand in strands {
                try check()
                stops.removeAll(keepingCapacity: true)
                for node in Self.rest(of: nodes, from: { $0.x >= strand.low.x }) {
                    guard node.x <= strand.high.x else { break }
                    if Self.passes(strand, node) { stops.append(node) }
                }
                let run = strand.run
                if zip(stops, stops.dropFirst()).contains(where: { ($1 - $0).dot(run) <= 0 }) {
                    stops.sort { ($1 - $0).dot(run) > 0 }
                }
                for (from, to) in zip(stops, stops.dropFirst()) {
                    pieces.append(Strand(low: min(from, to), high: max(from, to), turns: from < to ? strand.turns : .zero &- strand.turns))
                }
            }
            pieces.sort { $0.low != $1.low ? $0.low < $1.low : $0.high < $1.high }

            var edges: [Strand] = []
            edges.reserveCapacity(pieces.count)
            for piece in pieces {
                if let last = edges.indices.last, edges[last].low == piece.low, edges[last].high == piece.high {
                    edges[last].turns &+= piece.turns
                } else {
                    edges.append(piece)
                }
            }
            edges.removeAll { $0.turns == .zero }
            return (edges, nodes)
        }

        static func boundary<Failure: Swift::Error>(
            of noded: [Strand],
            through nodes: [Node],
            where filled: (SIMD2<Int>) -> Bool,
            check: () throws(Failure) -> Void
        ) throws(Failure) -> [(from: Node, to: Node)] {
            let edges = noded.sorted { $0.low != $1.low ? $0.low < $1.low : $0.run.cross($1.run) > 0 }
            var sides: [(from: Node, to: Node)] = []
            sides.reserveCapacity(edges.count)
            var status: [(edge: Strand, above: SIMD2<Int>)] = []
            status.reserveCapacity(edges.count)
            var starting: [(edge: Strand, above: SIMD2<Int>)] = []
            var next = edges.startIndex
            for node in nodes {
                try check()
                let ending = Self.rest(of: status) { $0.edge.run.cross(node - $0.edge.low) <= 0 }.prefix { $0.edge.high == node }.indices
                var winding = status.prefix(ending.lowerBound).last?.above ?? .zero
                starting.removeAll(keepingCapacity: true)
                while next < edges.endIndex, edges[next].low == node {
                    let edge = edges[next]
                    let below = filled(winding)
                    winding &+= edge.turns
                    starting.append((edge, winding))
                    let over = filled(winding)
                    if over, !below { sides.append((edge.low, edge.high)) }
                    if below, !over { sides.append((edge.high, edge.low)) }
                    next += 1
                }
                status.replaceSubrange(ending, with: starting)
            }
            return sides
        }

        static func rings(_ unsorted: [(from: Node, to: Node)]) -> [[Node]] {
            let sides = unsorted.sorted { $0.from != $1.from ? $0.from < $1.from : $0.to < $1.to }
            var used = [Bool](repeating: false, count: sides.count)
            var rings: [[Node]] = []
            var walk: [Node] = []
            walk.reserveCapacity(sides.count)
            for start in used.indices where !used[start] {
                walk.removeAll(keepingCapacity: true)
                var current: Int? = start
                var isForked = false
                while let place = current, !used[place] {
                    used[place] = true
                    let side = sides[place]
                    walk.append(side.from)
                    let ahead = Self.rest(of: sides) { $0.from >= side.to }.prefix { $0.from == side.to }
                    isForked = isForked || ahead.count > 1
                    let back = side.from - side.to
                    current = zip(ahead.indices, ahead).min { turns(from: back, to: $0.1.to - side.to, before: $1.1.to - side.to) }?.0
                }
                if isForked {
                    rings.append(contentsOf: parted(walk).map(canonical))
                } else {
                    rings.append(canonical(walk))
                }
            }
            rings.removeAll { !isWide($0) }
            rings.sort { one, two in
                let ((first, second), (third, fourth)) = (lead(one), lead(two))
                return first != third ? first < third : (fourth - third).cross(second - first) < 0
            }
            return rings
        }

        static func lead(_ ring: [Node]) -> (Node, Node) { (ring[0], ring[1]) }

        static func turns(from back: Node, to one: Node, before two: Node) -> Bool {
            func rank(_ cross: Int128) -> Int { cross < 0 ? 0 : cross == 0 ? 1 : 2 }
            let (first, second) = (rank(back.cross(one)), rank(back.cross(two)))
            return first != second ? first < second : one.cross(two) < 0
        }

        static func parted(_ walk: [Node]) -> [[Node]] {
            var loops: [[Node]] = []
            var trail: [Node] = []
            var places: [Node: Int] = [:]
            for node in walk {
                if let place = places[node] {
                    let loop = Array(trail[place...])
                    for left in loop { places[left] = nil }
                    trail.removeLast(loop.count)
                    loops.append(loop)
                }
                places[node] = trail.endIndex
                trail.append(node)
            }
            loops.append(trail)
            return loops
        }

        static func isWide(_ loop: [Node]) -> Bool {
            var area: Int128 = 0
            var length: Int128 = 0
            var previous = loop.last
            for node in loop {
                if let previous {
                    area &+= previous.cross(node)
                    length &+= (node - previous).reach
                }
                previous = node
            }
            return area.magnitude > (4 &* length).magnitude
        }

        static func canonical(_ loop: [Node]) -> [Node] {
            func node(_ place: Int) -> Node { loop[place % loop.count] }
            var start = 0
            var farthest: Int128 = 0
            for (index, corner) in zip(loop.indices, loop) {
                let away = corner - node(0)
                guard away.dot(away) > farthest else { continue }
                (start, farthest) = (index, away.dot(away))
            }
            var corner = node(start)
            var corners: [Node] = []
            corners.reserveCapacity(loop.count)
            corners.append(corner)
            var least = (place: 0, node: corner)
            var passed = start &+ 1
            for index in stride(from: start &+ 1, to: start &+ loop.count, by: 1) {
                let next = node(index &+ 1)
                guard !stride(from: passed, through: index, by: 1).allSatisfy({ isStraight(corner, node($0), next) }) else { continue }
                corner = node(index)
                if corner < least.node { least = (corners.endIndex, corner) }
                corners.append(corner)
                passed = index &+ 1
            }
            if least.place != 0 {
                reverse(&corners, from: 0, to: least.place)
                reverse(&corners, from: least.place, to: corners.count)
                reverse(&corners, from: 0, to: corners.count)
            }
            return corners
        }

        static func reverse(_ nodes: inout [Node], from: Int, to: Int) {
            var (low, high) = (from, to &- 1)
            while low < high {
                nodes.swapAt(low, high)
                low += 1
                high -= 1
            }
        }

        static func isStraight(_ one: Node, _ middle: Node, _ two: Node) -> Bool {
            let run = two - one
            let turn = (middle - one).cross(run)
            guard turn != 0 else { return true }
            return turn.magnitude <= (2 &* run.reach).magnitude && (middle - one).dot(two - middle) > 0
        }

        static func distinct(_ unsorted: consuming [Node]) -> [Node] {
            var nodes = unsorted
            nodes.sort()
            var kept = 0
            var last: Node?
            for index in nodes.indices {
                let node = nodes[index]
                guard node != last else { continue }
                nodes[kept] = node
                kept &+= 1
                last = node
            }
            nodes.removeLast(nodes.count &- kept)
            return nodes
        }

        static func count(_ node: Node, in rounded: inout [(node: Node, degree: Int)]) {
            let place = rest(of: rounded) { !($0.node < node) }.startIndex
            if rounded.indices.contains(place), rounded[place].node == node { rounded[place].degree &+= 1 }
        }

        static func isPassed(_ node: Node, in rounded: [(node: Node, degree: Int)]) -> Bool {
            rest(of: rounded) { !($0.node < node) }.first.map { $0.node == node && $0.degree == 2 } == true
        }

        static func rest<Element>(of elements: [Element], from holds: (Element) -> Bool) -> ArraySlice<Element> {
            var (low, high) = (elements.startIndex, elements.endIndex)
            while low < high {
                let middle = low &+ (high &- low) / 2
                if holds(elements[middle]) { high = middle } else { low = middle &+ 1 }
            }
            return elements[low...]
        }
    }
#endif
