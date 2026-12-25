#if Affine

    @usableFromInline
    struct Arrangement {

        var strands: [Strand] = []
        var smooth: Set<Node> = []
        var held: [Node: Node] = [:]
        var moved: [Node: Node] = [:]

        @usableFromInline
        init() {}
    }

    extension Arrangement {

        mutating func hold(_ node: Node) -> Node {
            if !moved.isEmpty, let known = moved[node] { return known }
            let (column, row) = (node.x >> 1, node.y >> 1)
            let (beside, over) = (node.x & 1 == 0 ? column - 1 : column + 1, node.y & 1 == 0 ? row - 1 : row + 1)
            for cell in [Node(x: column, y: row), Node(x: beside, y: row), Node(x: column, y: over), Node(x: beside, y: over)] {
                guard let near = held[cell], abs(near.x - node.x) <= 1, abs(near.y - node.y) <= 1 else { continue }
                if near != node { moved[node] = near }
                return near
            }
            held[Node(x: column, y: row)] = node
            return node
        }

        @usableFromInline
        mutating func add(_ ring: [Corner], layer: Int) {
            guard let last = ring.last else { return }
            var previous = hold(last.node)
            for corner in ring {
                let node = hold(corner.node)
                if corner.smooth { smooth.insert(node) }
                if node != previous {
                    var turns = SIMD2<Int>.zero
                    turns[layer] = previous < node ? 1 : -1
                    strands.append(Strand(low: min(previous, node), high: max(previous, node), turns: turns))
                }
                previous = node
            }
        }

        @usableFromInline
        func loops<Failure: Swift::Error>(
            where filled: (SIMD2<Int>) -> Bool,
            check: () throws(Failure) -> Void
        ) throws(Failure) -> [[Corner]] {
            let edges = try noded(check)
            let sides = try boundary(of: edges, where: filled, check: check)
            var degrees: [Node: Int] = [:]
            if !smooth.isEmpty {
                for edge in edges {
                    if smooth.contains(edge.low) { degrees[edge.low, default: 0] += 1 }
                    if smooth.contains(edge.high) { degrees[edge.high, default: 0] += 1 }
                }
            }
            return Self.rings(sides).map { ring in
                ring.map { Corner(node: $0, smooth: degrees[$0] == 2) }
            }
        }
    }

    extension Arrangement {

        static func crossing(_ one: Strand, _ two: Strand) -> Node? {
            let (first, second) = (one.run, two.run)
            let low = first.cross(two.low - one.low)
            let high = first.cross(two.high - one.low)
            guard (low < 0 && high > 0) || (low > 0 && high < 0) else { return nil }
            let start = second.cross(one.low - two.low)
            let end = second.cross(one.high - two.low)
            guard (start < 0 && end > 0) || (start > 0 && end < 0) else { return nil }
            let part = start > 0 ? start : -start
            let whole = start > 0 ? start - end : end - start
            func along(_ length: Int64) -> Int64 {
                let (quotient, remainder) = (2 * part * Int128(length) + whole).quotientAndRemainder(dividingBy: 2 * whole)
                return Int64(remainder < 0 ? quotient - 1 : quotient)
            }
            return Node(x: one.low.x + along(first.x), y: one.low.y + along(first.y))
        }

        static func passes(_ edge: Strand, _ node: Node) -> Bool {
            let start = Node(x: 2 * edge.low.x, y: 2 * edge.low.y)
            let end = Node(x: 2 * edge.high.x, y: 2 * edge.high.y)
            let (left, right) = (2 * node.x - 1, 2 * node.x + 1)
            let (bottom, top) = (2 * node.y - 1, 2 * node.y + 1)
            guard start.x < right, end.x >= left, min(start.y, end.y) < top, max(start.y, end.y) >= bottom else { return false }
            let run = end - start
            func side(_ x: Int64, _ y: Int64) -> Int128 { run.cross(Node(x: x, y: y) - start) }
            if run.y >= 0 {
                let above = side(left, top)
                let below = side(right, bottom)
                return (above > 0 || (above == 0 && run.x == 0)) && (below < 0 || (below == 0 && run.y == 0))
            }
            return side(right, top) > 0 && side(left, bottom) <= 0
        }

        func noded<Failure: Swift::Error>(_ check: () throws(Failure) -> Void) throws(Failure) -> [Strand] {
            let strands = self.strands.sorted { $0.low < $1.low }
            var nodes: [Node] = []
            nodes.reserveCapacity(2 * strands.count)
            var active: [Strand] = []
            for strand in strands {
                try check()
                nodes.append(strand.low)
                nodes.append(strand.high)
                active.removeAll { $0.high.x < strand.low.x }
                let (bottom, top) = (min(strand.low.y, strand.high.y), max(strand.low.y, strand.high.y))
                for other in active where min(other.low.y, other.high.y) <= top && max(other.low.y, other.high.y) >= bottom {
                    if let node = Self.crossing(strand, other) { nodes.append(node) }
                }
                active.append(strand)
            }
            nodes = Self.distinct(nodes)

            var pieces: [Strand] = []
            pieces.reserveCapacity(strands.count)
            for strand in strands {
                try check()
                var stops: [Node] = []
                var index = Self.first(in: nodes) { $0.x >= strand.low.x - 1 }
                while index < nodes.endIndex, nodes[index].x <= strand.high.x + 1 {
                    if Self.passes(strand, nodes[index]) { stops.append(nodes[index]) }
                    index += 1
                }
                let run = strand.run
                stops.sort { ($1 - $0).dot(run) > 0 }
                for (from, to) in zip(stops, stops.dropFirst()) {
                    pieces.append(Strand(low: min(from, to), high: max(from, to), turns: from < to ? strand.turns : .zero &- strand.turns))
                }
            }
            pieces.sort { $0.low != $1.low ? $0.low < $1.low : $0.high < $1.high }

            var edges: [Strand] = []
            edges.reserveCapacity(pieces.count)
            for piece in pieces {
                if let last = edges.last, last.low == piece.low, last.high == piece.high {
                    edges[edges.endIndex - 1].turns &+= piece.turns
                } else {
                    edges.append(piece)
                }
            }
            edges.removeAll { $0.turns == .zero }
            return edges
        }

        func boundary<Failure: Swift::Error>(
            of noded: [Strand],
            where filled: (SIMD2<Int>) -> Bool,
            check: () throws(Failure) -> Void
        ) throws(Failure) -> [(from: Node, to: Node)] {
            let edges = noded.sorted { $0.low != $1.low ? $0.low < $1.low : $0.run.cross($1.run) > 0 }
            var sides: [(from: Node, to: Node)] = []
            var above = [SIMD2<Int>](repeating: .zero, count: edges.count)
            var status: [Int] = []
            var next = edges.startIndex
            for node in Self.distinct(edges.flatMap { [$0.low, $0.high] }) {
                try check()
                let position = Self.first(in: status) { edges[$0].run.cross(node - edges[$0].low) <= 0 }
                var end = position
                while end < status.endIndex, edges[status[end]].high == node { end += 1 }
                var winding = position > 0 ? above[status[position - 1]] : .zero
                let start = next
                while next < edges.endIndex, edges[next].low == node {
                    let edge = edges[next]
                    let below = filled(winding)
                    winding &+= edge.turns
                    above[next] = winding
                    let over = filled(winding)
                    if over, !below { sides.append((edge.low, edge.high)) }
                    if below, !over { sides.append((edge.high, edge.low)) }
                    next += 1
                }
                status.replaceSubrange(position..<end, with: start..<next)
            }
            return sides
        }

        static func rings(_ unsorted: [(from: Node, to: Node)]) -> [[Node]] {
            let sides = unsorted.sorted { $0.from != $1.from ? $0.from < $1.from : $0.to < $1.to }
            var used = [Bool](repeating: false, count: sides.count)
            var rings: [[Node]] = []
            for start in sides.indices where !used[start] {
                var walk: [Node] = []
                var current = start
                var forks = false
                while !used[current] {
                    used[current] = true
                    let side = sides[current]
                    walk.append(side.from)
                    var best = first(in: sides) { $0.from >= side.to }
                    var other = best + 1
                    while other < sides.endIndex, sides[other].from == side.to {
                        forks = true
                        if turns(from: side.from - side.to, to: sides[other].to - side.to, before: sides[best].to - side.to) {
                            best = other
                        }
                        other += 1
                    }
                    current = best
                }
                if forks {
                    rings.append(contentsOf: parted(walk).map(canonical))
                } else {
                    rings.append(canonical(walk))
                }
            }
            return rings.filter(isWide).sorted { one, two in
                if one[0] != two[0] { return one[0] < two[0] }
                return (two[1] - two[0]).cross(one[1] - one[0]) < 0
            }
        }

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
                    loops.append(Array(trail[place...]))
                    for left in trail[place...] { places[left] = nil }
                    trail.removeSubrange(place...)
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
            var previous = loop[loop.endIndex - 1] - loop[0]
            for node in loop {
                let current = node - loop[0]
                let run = current - previous
                area += previous.cross(current)
                length += Int128(max(abs(run.x), abs(run.y)))
                previous = current
            }
            return abs(area) > 4 * length
        }

        static func canonical(_ loop: [Node]) -> [Node] {
            func reach(_ node: Node) -> Int128 { (node - loop[0]).dot(node - loop[0]) }
            guard let start = loop.indices.max(by: { reach(loop[$0]) < reach(loop[$1]) }) else { return loop }
            var corners: [Node] = []
            corners.reserveCapacity(loop.count)
            corners.append(loop[start])
            var passed = start + 1
            for index in (start + 1)..<(start + loop.count) {
                let next = loop[(index + 1) % loop.count]
                let straight = (passed...index).allSatisfy { isStraight(corners[corners.endIndex - 1], loop[$0 % loop.count], next) }
                if !straight {
                    corners.append(loop[index % loop.count])
                    passed = index + 1
                }
            }
            guard let first = corners.indices.min(by: { corners[$0] < corners[$1] }) else { return corners }
            return Array(corners[first...] + corners[..<first])
        }

        static func isStraight(_ one: Node, _ middle: Node, _ two: Node) -> Bool {
            let run = two - one
            let turn = (middle - one).cross(run)
            guard turn != 0 else { return true }
            return abs(turn) <= 2 * Int128(max(abs(run.x), abs(run.y))) && (middle - one).dot(two - middle) > 0
        }

        static func distinct(_ nodes: [Node]) -> [Node] {
            var result: [Node] = []
            result.reserveCapacity(nodes.count)
            for node in nodes.sorted() where result.last != node { result.append(node) }
            return result
        }

        static func first<Element>(in elements: [Element], where holds: (Element) -> Bool) -> Int {
            var (low, high) = (elements.startIndex, elements.endIndex)
            while low < high {
                let middle = (low + high) / 2
                if holds(elements[middle]) { high = middle } else { low = middle + 1 }
            }
            return low
        }
    }
#endif
