#if Affine
    extension Arrangement {

        @usableFromInline
        struct Corner {

            @usableFromInline var node: Node
            @usableFromInline var smooth: Bool

            @usableFromInline
            init(node: Node, smooth: Bool) {
                self.node = node
                self.smooth = smooth
            }
        }
    }
#endif
