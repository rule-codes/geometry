#if Affine
    extension Geometry.Annulus {

        /// One of the two edges of an annulus: the inner, round the hole, or the outer.
        public enum Edge: Sendable, Hashable, CaseIterable {

            case inner

            case outer
        }
    }
#endif
