import Foundation

public enum Pairs {
    public struct End: Sendable, Hashable {
        public var id: String
        public var place: Links.Place
        public var ref: Links.Ref

        public init(id: String, place: Links.Place, ref: Links.Ref) {
            self.id = id
            self.place = place
            self.ref = ref
        }
    }

    public struct Pair: Sendable, Hashable {
        public let frame: Link.Frame
        public internal(set) var link: Link.Link
        public internal(set) var a: End
        public internal(set) var b: End

        public init(frame: Link.Frame, link: Link.Link, a: End, b: End) {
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

        mutating func placeB() {
            b.place = frame.gridNear(frame.at(a.place).add(vec()), b.place)
        }

        mutating func amount(_ d: Axis.Ints) -> String {
            let next = link.delta.add(d)
            if next.r < 0 {
                let r = link.dir().r
                let shown = r == r.rounded() ? String(Int(r)) : String(r)
                return "\(name) r: adding \(d.r >= 0 ? "+" : "")\(d.r) would take r below 0, so it stays at \(shown)"
            }
            link.delta = next
            placeB()
            return ""
        }

        mutating func setRef(_ id: String, _ m: Links.SetRef) -> Bool {
            if id == b.id {
                b.ref.set(m)
            }
            guard id == a.id else {
                return false
            }
            a.ref.set(m)
            placeB()
            return true
        }

        mutating func setS(_ v: Int) {
            a.ref.s = v
            b.ref.s = v
            link.setS(v)
        }

        mutating func aMoved(_ place: Links.Place) {
            a.place = place
        }
    }
}
