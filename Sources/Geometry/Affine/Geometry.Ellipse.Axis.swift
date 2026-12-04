#if Affine
    extension Geometry.Ellipse {

        /// One of the two axes of an ellipse: the major, the longest diameter, or the minor, perpendicular to it.
        public enum Axis: Sendable, Hashable, CaseIterable {

            case major

            case minor
        }
    }
#endif
