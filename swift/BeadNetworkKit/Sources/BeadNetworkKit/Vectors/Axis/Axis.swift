public enum Axis {
    public static let phi = "phi"
    public static let theta = "theta"
    public static let r = "r"

    public struct Ints: Sendable, Hashable {
        public var phi: Int
        public var theta: Int
        public var r: Int
        public var s: Int

        public init(phi: Int = 0, theta: Int = 0, r: Int = 0, s: Int = 0) {
            self.phi = phi
            self.theta = theta
            self.r = r
            self.s = s
        }

        public func add(_ b: Ints) -> Ints {
            Ints(phi: phi + b.phi, theta: theta + b.theta, r: r + b.r, s: s)
        }

        public func sub(_ b: Ints) -> Ints { add(Ints(phi: -b.phi, theta: -b.theta, r: -b.r)) }

        public var isZero: Bool { phi == 0 && theta == 0 && r == 0 }

        public subscript(k: String) -> Int {
            get {
                switch k {
                case Axis.r: r
                case Axis.theta: theta
                default: phi
                }
            }
            set {
                switch k {
                case Axis.r: r = newValue
                case Axis.theta: theta = newValue
                default: phi = newValue
                }
            }
        }
    }
}
