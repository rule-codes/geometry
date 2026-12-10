#if Affine
    extension Geometry.Polyline {

        @frozen public enum Closure: Sendable, Hashable {
            case open
            case closed
        }
    }
#endif
