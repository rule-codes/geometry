#if Affine
    extension Geometry.Path.Stroke {

        @frozen public enum Cut: Sendable, Hashable, CaseIterable {

            case bevel

            case tangent
        }
    }
#endif
