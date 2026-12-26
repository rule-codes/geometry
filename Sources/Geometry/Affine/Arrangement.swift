#if Affine

    @usableFromInline
    struct Arrangement {

        var nodes: [Node] = []
        var rings: [(end: Int, layer: Int)] = []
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
            guard nodes.endIndex > rings.last?.end ?? 0 else { return }
            rings.append((nodes.endIndex, layer))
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
            var idle: [Range<Int>] = []
            var start = nodes.startIndex
            for (end, layer) in rings {
                let count = strands.count
                var previous = nodes[end - 1]
                for node in nodes[start..<end] {
                    if node != previous {
                        var turns = SIMD2<Int>.zero
                        turns[layer] = previous < node ? 1 : -1
                        strands.append(Strand(low: min(previous, node), high: max(previous, node), turns: turns))
                    }
                    previous = node
                }
                if strands.count == count { idle.append(start..<end) }
                start = end
            }
            if !idle.isEmpty {
                var ends: [Node] = []
                ends.reserveCapacity(2 * strands.count)
                for strand in strands {
                    ends.append(strand.low)
                    ends.append(strand.high)
                }
                places = Self.distinct(ends)
            }
            let (edges, stops) = try Self.noded(strands, through: places, check)
            let sides = try Self.boundary(of: edges, through: stops, where: filled, check: check)
            let rounded = Self.distinct(smooth)
            var degrees = [Int](repeating: 0, count: rounded.count)
            if !rounded.isEmpty {
                for edge in edges {
                    if let place = Self.place(of: edge.low, in: rounded) { degrees[place] += 1 }
                    if let place = Self.place(of: edge.high, in: rounded) { degrees[place] += 1 }
                }
            }
            return Self.rings(sides).map { ring in
                ring.map { node in
                    Corner(node: node, smooth: !rounded.isEmpty && Self.place(of: node, in: rounded).map { degrees[$0] == 2 } == true)
                }
            }
        }
    }

    extension Arrangement {

        static func crowded(_ places: [Node]) -> Bool {
            for index in places.indices {
                let node = places[index]
                if index + 1 < places.endIndex, places[index + 1].x == node.x, places[index + 1].y - node.y <= 1 { return true }
                let beside = Node(x: node.x + 1, y: node.y - 1)
                let next = first(in: places) { !($0 < beside) }
                if next < places.endIndex, places[next].x == beside.x, places[next].y <= node.y + 1 { return true }
            }
            return false
        }

        mutating func merge() {
            var held: [Node: Node] = [:]
            var moved: [Node: Node] = [:]
            func hold(_ node: Node) -> Node {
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
            var start = nodes.startIndex
            for (end, _) in rings {
                _ = hold(nodes[end - 1])
                for index in start..<end { nodes[index] = hold(nodes[index]) }
                start = end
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
                var index = Self.first(in: nodes) { $0.x >= strand.low.x - 1 }
                while index < nodes.endIndex, nodes[index].x <= strand.high.x + 1 {
                    if Self.passes(strand, nodes[index]) { stops.append(nodes[index]) }
                    index += 1
                }
                let run = strand.run
                if stops.indices.dropFirst().contains(where: { (stops[$0] - stops[$0 - 1]).dot(run) <= 0 }) {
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
                if let last = edges.last, last.low == piece.low, last.high == piece.high {
                    edges[edges.endIndex - 1].turns &+= piece.turns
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
            var above = [SIMD2<Int>](repeating: .zero, count: edges.count)
            var status: [Int] = []
            status.reserveCapacity(edges.count)
            var next = edges.startIndex
            for node in nodes {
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
            var walk: [Node] = []
            walk.reserveCapacity(sides.count)
            for start in sides.indices where !used[start] {
                walk.removeAll(keepingCapacity: true)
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
            rings.removeAll { !isWide($0) }
            rings.sort { one, two in
                if one[0] != two[0] { return one[0] < two[0] }
                return (two[1] - two[0]).cross(one[1] - one[0]) < 0
            }
            return rings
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
            if first != 0 {
                reverse(&corners, from: 0, to: first)
                reverse(&corners, from: first, to: corners.count)
                reverse(&corners, from: 0, to: corners.count)
            }
            return corners
        }

        static func reverse(_ nodes: inout [Node], from: Int, to: Int) {
            var (low, high) = (from, to - 1)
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
            return abs(turn) <= 2 * Int128(max(abs(run.x), abs(run.y))) && (middle - one).dot(two - middle) > 0
        }

        static func distinct(_ unsorted: consuming [Node]) -> [Node] {
            var nodes = unsorted
            guard !nodes.isEmpty else { return nodes }
            nodes.sort()
            var kept = 1
            for index in 1..<nodes.endIndex where nodes[index] != nodes[kept - 1] {
                nodes[kept] = nodes[index]
                kept += 1
            }
            nodes.removeLast(nodes.count - kept)
            return nodes
        }

        static func place(of node: Node, in sorted: [Node]) -> Int? {
            let index = first(in: sorted) { !($0 < node) }
            return index < sorted.endIndex && sorted[index] == node ? index : nil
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
