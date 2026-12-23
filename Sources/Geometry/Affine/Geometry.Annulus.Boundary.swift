#if Affine
    extension Geometry.Annulus {

        @frozen public enum Boundary: Hashable, CaseIterable {

            case inner

            case outer
        }
    }
#endif
