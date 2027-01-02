#if Affine
    extension Geometry.Path.Stroke {

        @frozen public enum Cut: Hashable, CaseIterable {

            case bevel

            case tangent
        }
    }
#endif
