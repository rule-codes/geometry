#if Affine
    extension Geometry.Region.Sample {

        /// The side of a region's boundary a point lies on.
        public enum Side: Sendable, Hashable {
            case inside
            case outside
        }
    }
#endif
