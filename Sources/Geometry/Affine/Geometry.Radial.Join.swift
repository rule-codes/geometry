#if Affine
    extension Geometry.Radial {

        @frozen public enum Join {

            case straight

            case smooth
        }
    }

    extension Geometry.Radial.Join: Sendable {}
    extension Geometry.Radial.Join: Equatable {}
    extension Geometry.Radial.Join: Hashable {}
#endif
