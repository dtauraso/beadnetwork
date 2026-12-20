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

        public var per: Int { max(1, s) }

        public var ticks: Link.Angles { Link.Angles(phi: Double(phi) / Double(per), theta: Double(theta) / Double(per)) }

        public mutating func rescale(_ to: Int) {
            let from = per
            let to = max(1, to)
            self = Ref(phi: phi * to / from, theta: theta * to / from, s: to)
        }
    }

    public static func refTurn(_ ref: Ref) -> Link.Turn {
        let t = Double(Link.turnTicks * ref.per)
        return Link.Turn(phi: Double(ref.phi) / t, theta: Double(ref.theta) / t)
    }

    public static func mustBeRefCount(_ id: String, _ ref: Ref) {
        let most = 1 << 40
        for v in [ref.phi, ref.theta, ref.s] where v > most || v < -most {
            preconditionFailure("Links.mustBeRefCount: node \(id) holds \(v) in a ref file, which is a float64 read as an int64 — the reference Δφ, Δθ and s are whole numbers stored as int64, so this file was written before they were")
        }
    }
}
