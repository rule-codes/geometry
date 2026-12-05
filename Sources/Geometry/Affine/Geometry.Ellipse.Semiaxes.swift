#if Affine

    extension Geometry.Ellipse {

        /// The semi-major and semi-minor lengths of an ellipse: half its diameter along its major axis and half
        /// its diameter along its minor axis. Nothing here holds the major above the minor.
        public struct Semiaxes {

            /// Half the diameter along the major axis.
            public var major: Geometry.Length

            /// Half the diameter along the minor axis.
            public var minor: Geometry.Length

            @inlinable
            public init(major: Geometry.Length, minor: Geometry.Length) {
                self.major = major
                self.minor = minor
            }
        }
    }

    extension Geometry.Ellipse.Semiaxes {

        /// The semiaxes of a circle: both lengths are the radius.
        @inlinable
        public init(radius: Geometry.Radius) {
            self.init(major: radius, minor: radius)
        }
    }

    extension Geometry.Ellipse.Semiaxes: Sendable where Scalar: Sendable {}
    extension Geometry.Ellipse.Semiaxes: Equatable where Scalar: Equatable {}
    extension Geometry.Ellipse.Semiaxes: Hashable where Scalar: Hashable {}
#endif
