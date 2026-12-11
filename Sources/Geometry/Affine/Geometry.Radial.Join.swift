#if Affine
    extension Geometry.Radial {

        // UNFROZEN: the ways to join a radial outline's corners may grow.
        public enum Join {

            case straight

            case smooth
        }
    }

    extension Geometry.Radial.Join: Sendable {}
    extension Geometry.Radial.Join: Equatable {}
    extension Geometry.Radial.Join: Hashable {}
#endif
