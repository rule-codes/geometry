#if Affine
    extension Geometry.Annulus {

        @frozen public enum Boundary: Sendable, Hashable, CaseIterable {

            case inner

            case outer
        }
    }
#endif
