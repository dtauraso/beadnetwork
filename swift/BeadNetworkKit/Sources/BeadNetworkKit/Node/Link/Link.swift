extension Link {
    public struct Angles: Sendable, Hashable {
        public var phi: Double
        public var theta: Double
        public var r: Double

        public init(phi: Double = 0, theta: Double = 0, r: Double = 0) {
            self.phi = phi
            self.theta = theta
            self.r = r
        }
    }

    public struct Sum: Sendable, Hashable {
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

        var per: Int { max(1, s) }

        public func angles() -> Angles {
            let f = Double(per)
            return Angles(phi: Double(phi) / f, theta: Double(theta) / f, r: Double(r) / f)
        }

        public func add(_ a: Axis.Ints) -> Sum {
            let p = per
            return Sum(phi: phi + a.phi * p, theta: theta + a.theta * p, r: r + a.r * p, s: s)
        }

        public mutating func rescale(_ to: Int) {
            let from = per
            let to = max(1, to)
            self = Sum(phi: phi * to / from, theta: theta * to / from, r: r * to / from, s: to)
        }

        public func drawn() -> (Int, Angles) {
            let p = per
            return (p, Angles(phi: Double(phi), theta: Double(theta), r: Double(r) / Double(p)))
        }
    }

    public struct Link: Sendable, Hashable {
        public var from: String
        public var to: String
        public var delta: Sum
        public var next: [String]
        public var place: Int

        public init(from: String, to: String, delta: Sum, next: [String] = [], place: Int = 1) {
            self.from = from
            self.to = to
            self.delta = delta
            self.next = next
            self.place = place
        }

        public var nextNames: [String] { next.map { to + "→" + $0 } }

        public var file: Package.InFile {
            Package.InFile(phi: delta.phi, theta: delta.theta, r: delta.r, s: delta.s, next: next.isEmpty ? nil : next, place: place)
        }

        public init(from: String, to: String) {
            self.init(from: from, to: to, delta: Sum(r: 2, s: 1))
        }

        public var name: String { from + "→" + to }

        public func dir() -> Angles {
            let d = delta.angles()
            return Angles(phi: wrap(1, d.phi), theta: wrap(1, d.theta), r: d.r)
        }

        public mutating func setS(_ s: Int) { delta.rescale(s) }
    }

    public static func shownS(_ s: Int) -> Int { max(1, s) }

    public static func normalized(_ l: Link, _ s: Int) -> Link {
        var l = l
        l.setS(s)
        return l
    }
}
