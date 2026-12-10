#if Affine
    extension Geometry.Region.Sample {

        @frozen public enum Side: Sendable, Hashable {
            case inside
            case outside
        }
    }
#endif
