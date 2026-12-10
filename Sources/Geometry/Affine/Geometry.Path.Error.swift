#if Affine
    extension Geometry.Path {

        @frozen public enum Error: Swift::Error, Sendable, Hashable {

            case tolerance

            case width

            case limit
        }
    }
#endif
