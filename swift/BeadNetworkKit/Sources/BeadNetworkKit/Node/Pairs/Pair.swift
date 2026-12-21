import Foundation

public enum Pairs {
    public struct Pair: Sendable {
        public let frame: Link.Frame
        public internal(set) var link: Link.Link
        let a: Places.Handle
        let b: Places.Handle

        public init(frame: Link.Frame, link: Link.Link, a: Places.Handle, b: Places.Handle) {
            if link.from != a.id || link.to != b.id {
                preconditionFailure("Pairs.Pair.init: pair \(link.name) was made with nodes \(a.id) and \(b.id) — the maker looks a up by the link's from and b by its to, so the two disagree only when it looks up the wrong node")
            }
            self.frame = frame
            self.link = link
            self.a = a
            self.b = b
        }

        public var name: String { link.name }

        func apply(_ edits: Package.Edits?) async {
            guard let p = await a.read() else {
                return
            }
            let at = frame.at(p.polar).add(frame.linkVec(link, Links.refTurn(p.ref)))
            b.send(.toward(at, edits))
        }

        mutating func amount(_ d: Axis.Ints) -> String {
            let next = link.delta.add(d)
            if next.r < 0 {
                let r = link.dir().r
                let shown = r == r.rounded() ? String(Int(r)) : String(r)
                return "\(name) r: adding \(d.r >= 0 ? "+" : "")\(d.r) would take r below 0, so it stays at \(shown)"
            }
            link.delta = next
            return ""
        }
    }
}
