public enum Links {
    public typealias PolarCounts = polarindex.PolarCounts

    public struct Ref: Sendable, Hashable {
        public var phi: Int
        public var theta: Int
        public var s: Int

        public init(phi: Int = 0, theta: Int = 0, s: Int = 0) {
            self.phi = phi
            self.theta = theta
            self.s = s
        }
    }

    public static func refTurn(_ ref: Ref) -> Link.Turn {
        Link.Turn(phi: Double(ref.phi) / Double(Link.turnTicks), theta: Double(ref.theta) / Double(Link.turnTicks))
    }

    public static func mustBeRefCount(_ id: String, _ ref: Ref) {
        let most = 1 << 40
        for v in [ref.phi, ref.theta, ref.s] where v > most || v < -most {
            preconditionFailure("Links.mustBeRefCount: node \(id) holds \(v) in a ref file, which is a float64 read as an int64 — the reference Δφ, Δθ and s are whole numbers stored as int64, so this file was written before they were")
        }
    }
}
