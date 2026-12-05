#if Affine
    extension Geometry.Annulus {

        /// One of the two boundaries of an annulus: the inner, round the hole, or the outer.
        public enum Boundary: Sendable, Hashable, CaseIterable {

            case inner

            case outer
        }

        @available(*, deprecated, renamed: "Boundary")
        public typealias Edge = Boundary
    }
#endif
