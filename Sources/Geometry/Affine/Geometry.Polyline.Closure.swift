#if Affine
    extension Geometry.Polyline {

        @frozen public enum Closure: Hashable {
            case open
            case closed
        }
    }
#endif
