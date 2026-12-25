extension Links {
    public struct SetRef: Sendable, Hashable {
        public var k: String
        public var v: Int
        public var s: Int

        public init(k: String, v: Int, s: Int) {
            self.k = k
            self.v = v
            self.s = s
        }
    }
}

extension Links.Ref {
    mutating func set(_ m: Links.SetRef) {
        rescale(m.s)
        if m.k == Axis.theta {
            theta = m.v
        } else {
            phi = m.v
        }
    }
}
