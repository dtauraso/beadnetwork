extension Links {
    public struct SetRef: Sendable, Hashable {
        public var k: String
        public var v: Int

        public init(k: String, v: Int) {
            self.k = k
            self.v = v
        }
    }
}

extension Links.Ref {
    mutating func set(_ m: Links.SetRef) {
        if m.k == Axis.theta {
            theta = m.v
        } else {
            phi = m.v
        }
    }
}
