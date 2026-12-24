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
        public var link = ""
        public var a = ""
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
    }

    public static func drawn(_ places: [Places.Place], _ links: [Link.Link], _ frame: Link.Frame, _ sceneCenter: Link.Vec3) -> Drawn {
        let nodes = places.sorted { byBytes($0.id, $1.id) }.map { drawn($0, frame, sceneCenter) }
        let byId = Dictionary(places.map { ($0.id, $0) }) { a, _ in a }
        let arrows = sortLinks(links).compactMap { l in byId[l.from].map { drawn(l, $0, frame, sceneCenter) } }
        return Drawn(sceneCenter: sceneCenter, nodes: nodes, arrows: arrows)
    }

    static func drawn(_ l: Link.Link, _ a: Places.Place, _ frame: Link.Frame, _ sceneCenter: Link.Vec3) -> Arrow {
        Arrow(from: sceneCenter.add(frame.at(a.polar)), to: sceneCenter.add(end(frame, l, a)), kind: .start, link: l.name, a: a.id)
    }

    static func end(_ frame: Link.Frame, _ link: Link.Link, _ a: Places.Place) -> Link.Vec3 {
        frame.at(a.polar).add(frame.linkVec(link, Links.refTurn(a.ref)))
    }

    public static func drawn(_ e: Places.Place, _ frame: Link.Frame, _ sceneCenter: Link.Vec3) -> DrawnNode {
        let c = sceneCenter.add(frame.at(e.polar))
        let (phi, theta) = frame.refVecs(e.ref.s, Links.refTurn(e.ref))
        let refs = [phi, theta].map { Arrow(from: c, to: c.add($0), kind: .ref) }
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
