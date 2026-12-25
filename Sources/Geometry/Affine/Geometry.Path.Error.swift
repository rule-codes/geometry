#if Affine
    extension Geometry.Path {

        // UNFROZEN: errors gain cases as path operations grow.
        public enum Error: Swift::Error, Sendable, Hashable {

            case tolerance

            case width

            case limit

            case coordinate

            case cancelled
        }
    }
#endif
