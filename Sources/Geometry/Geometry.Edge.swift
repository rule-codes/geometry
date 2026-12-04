extension Geometry {

    /// Whether the edge of a region counts as part of it when a point is tested against the region.
    public enum Edge: Sendable, Hashable, CaseIterable {

        /// A point on the edge is in the region: the closed region.
        case included

        /// A point on the edge is not in the region: the open region, its interior.
        case excluded
    }
}
