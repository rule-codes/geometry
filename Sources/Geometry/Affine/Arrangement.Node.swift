#if Affine
    extension Arrangement {

        @usableFromInline
        struct Node: Hashable, Comparable {

            @usableFromInline var x: Int64
            @usableFromInline var y: Int64

            @usableFromInline
            init(x: Int64, y: Int64) {
                self.x = x
                self.y = y
            }
        }
    }

    extension Arrangement.Node {

        @usableFromInline
        static func < (left: Self, right: Self) -> Bool {
            left.x != right.x ? left.x < right.x : left.y < right.y
        }

        static func - (left: Self, right: Self) -> Self {
            Self(x: left.x &- right.x, y: left.y &- right.y)
        }

        func cross(_ other: Self) -> Int128 {
            Int128(x) &* Int128(other.y) &- Int128(y) &* Int128(other.x)
        }

        var reach: Int128 { Int128(max(x.magnitude, y.magnitude)) }

        func dot(_ other: Self) -> Int128 {
            Int128(x) &* Int128(other.x) &+ Int128(y) &* Int128(other.y)
        }
    }
#endif
