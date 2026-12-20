import Foundation

public enum Pairs {
    public struct A: Sendable, Hashable {
        public var id: String
        public var polar: Links.PolarCounts
        public var ref: Links.Ref

        public init(id: String, polar: Links.PolarCounts, ref: Links.Ref) {
            self.id = id
            self.polar = polar
            self.ref = ref
        }
    }

    public struct B: Sendable, Hashable {
        public var id: String
        public var polar: Links.PolarCounts

        public init(id: String, polar: Links.PolarCounts) {
            self.id = id
            self.polar = polar
        }
    }

    public struct Pair: Sendable, Hashable {
        public let frame: Link.Frame
        public internal(set) var link: Link.Link
        public internal(set) var a: A
        public internal(set) var b: B

        public init(frame: Link.Frame, link: Link.Link, a: A, b: B) {
            if link.from != a.id || link.to != b.id {
                preconditionFailure("Pairs.Pair.init: pair \(link.name) was made with ends \(a.id) and \(b.id) — the maker reads a from the link's from and b from its to, so the two disagree only when it reads the wrong node")
            }
            self.frame = frame
            self.link = link
            self.a = a
            self.b = b
        }

        public var name: String { link.name }

        public func vec() -> Link.Vec3 {
            frame.linkVec(link, Links.refTurn(a.ref))
        }

        mutating func polarB() {
            b.polar = frame.gridNear(frame.at(a.polar).add(vec()), b.polar)
        }

        mutating func amount(_ d: Axis.Ints) -> String {
            let next = link.delta.add(d)
            if next.r < 0 {
                let r = link.dir().r
                let shown = r == r.rounded() ? String(Int(r)) : String(r)
                return "\(name) r: adding \(d.r >= 0 ? "+" : "")\(d.r) would take r below 0, so it stays at \(shown)"
            }
            link.delta = next
            polarB()
            return ""
        }

        mutating func from(_ p: Links.PolarCounts) {
            a.polar = p
            polarB()
        }

        mutating func reach(from p: Links.PolarCounts) -> String {
            a.polar = p
            guard let f = frame.fit(link, from: a.polar, to: b.polar, near: a.ref) else {
                return "\(name): \(b.id) feeds the pair this press started from, so it stays, and no turn of \(a.id) points this link's φ θ at it"
            }
            a.ref.phi = f.ref.phi
            a.ref.theta = f.ref.theta
            link.delta.r = f.r
            return ""
        }

        mutating func setRef(_ m: Links.SetRef) {
            a.ref.set(m)
            polarB()
        }

        mutating func setS(_ v: Int) {
            a.ref.rescale(v)
            link.setS(v)
        }
    }
}
