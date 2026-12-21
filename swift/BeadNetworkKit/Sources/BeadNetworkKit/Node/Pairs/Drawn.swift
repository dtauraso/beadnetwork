import Foundation

extension Pairs {
    public enum ArrowKind: UInt8, Sendable {
        case start = 2
        case ref = 4
    }

    public struct Arrow: Sendable, Hashable {
        public var from: Link.Vec3
        public var to: Link.Vec3
        public var kind: ArrowKind
    }

    public struct DrawnNode: Sendable, Hashable {
        public var id: String
        public var center: Link.Vec3
        public var ticks: Int
        public var refs: [Arrow] = []
    }

    public struct Drawn: Sendable, Hashable {
        public var sceneCenter: Link.Vec3
        public var nodes: [DrawnNode]
        public var arrows: [Arrow]

        public var centers: [String: Link.Vec3] {
            Dictionary(uniqueKeysWithValues: nodes.map { ($0.id, $0.center) })
        }
    }

    public static func drawn(_ places: [Places.Place], _ links: [Link.Link], _ frame: Link.Frame, _ sceneCenter: Link.Vec3) -> Drawn {
        let nodes = places.sorted { byBytes($0.id, $1.id) }.map { drawn($0, frame, sceneCenter) }
        let at = Dictionary(nodes.map { ($0.id, $0.center) }) { a, _ in a }
        var arrows = sortLinks(links).compactMap { l in
            at[l.from].flatMap { a in at[l.to].flatMap { arrow(a, $0, .start) } }
        }
        for n in nodes {
            arrows += n.refs
        }
        return Drawn(sceneCenter: sceneCenter, nodes: nodes, arrows: arrows)
    }

    static func arrow(_ from: Link.Vec3, _ to: Link.Vec3, _ kind: ArrowKind) -> Arrow? {
        to.sub(from).length() < 1e-9 ? nil : Arrow(from: from, to: to, kind: kind)
    }

    public static func drawn(_ e: Places.Place, _ frame: Link.Frame, _ sceneCenter: Link.Vec3) -> DrawnNode {
        let c = sceneCenter.add(frame.at(e.polar))
        let (phi, theta) = frame.refVecs(e.ref.s, Links.refTurn(e.ref))
        let refs = [phi, theta].compactMap { arrow(c, c.add($0), .ref) }
        return DrawnNode(id: e.id, center: c, ticks: Link.turnTicks * e.ref.s, refs: refs)
    }

    static func byBytes(_ a: String, _ b: String) -> Bool {
        Array(a.utf8).lexicographicallyPrecedes(Array(b.utf8))
    }

    public static func sortLinks(_ ls: [Link.Link]) -> [Link.Link] {
        ls.enumerated().sorted { a, b in
            if a.element.from != b.element.from { return byBytes(a.element.from, b.element.from) }
            if a.element.to != b.element.to { return byBytes(a.element.to, b.element.to) }
            return a.offset < b.offset
        }.map(\.element)
    }
}
