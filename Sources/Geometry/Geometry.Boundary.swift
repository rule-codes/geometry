extension Geometry {

    @frozen public enum Boundary: Sendable, Hashable, CaseIterable {

        case included

        case excluded
    }
}
