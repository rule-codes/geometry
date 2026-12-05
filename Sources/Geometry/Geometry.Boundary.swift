extension Geometry {

    /// Whether the boundary of a region counts as part of it when a point is tested against the region.
    public enum Boundary: Sendable, Hashable, CaseIterable {

        /// A point on the boundary is in the region: the closed region.
        case included

        /// A point on the boundary is not in the region: the open region, its interior.
        case excluded
    }

    @available(*, deprecated, renamed: "Boundary")
    public typealias Edge = Boundary
}
