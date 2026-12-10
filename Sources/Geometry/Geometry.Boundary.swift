extension Geometry {

    @frozen public enum Boundary: Sendable, Hashable, CaseIterable {

        case included

        case excluded
    }

    @available(*, deprecated, renamed: "Boundary")
    public typealias Edge = Boundary
}
