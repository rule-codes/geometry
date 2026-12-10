extension Geometry where Scalar: ~Copyable {

    @frozen public enum Curvature: Sendable, Hashable, CaseIterable {

        case convex

        case concave
    }
}

extension Geometry.Curvature where Scalar: ~Copyable {

    @inlinable
    public var opposite: Self {
        switch self {
        case .convex: return .concave
        case .concave: return .convex
        }
    }

    @inlinable
    public static prefix func ! (value: Self) -> Self {
        value.opposite
    }
}

#if !hasFeature(Embedded)
    extension Geometry.Curvature: Codable where Scalar: ~Copyable {}
#endif
