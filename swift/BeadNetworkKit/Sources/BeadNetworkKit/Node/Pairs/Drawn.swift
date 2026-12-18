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

    public struct Part: Sendable, Hashable {
        public var key: String
        public var nodes: [DrawnNode]
        public var arrows: [Arrow]
    }

    public static func drawn(_ parts: [Part], lone: [DrawnNode], sceneCenter: Link.Vec3) -> Drawn {
        let sorted = parts.sorted { byBytes($0.key, $1.key) }
        var nodes: [String: DrawnNode] = [:]
        for n in lone {
            nodes[n.id] = n
        }
        for pass in 0..<2 {
            for p in sorted where p.nodes.count > pass {
                var n = p.nodes[pass]
                if n.refs.isEmpty, let was = nodes[n.id] {
                    let by = n.center.sub(was.center)
                    n.refs = was.refs.map { Arrow(from: $0.from.add(by), to: $0.to.add(by), kind: $0.kind) }
                }
                nodes[n.id] = n
            }
        }
        var arrows = sorted.flatMap(\.arrows)
        let ids = nodes.keys.sorted(by: byBytes)
        for id in ids {
            arrows += nodes[id]!.refs
        }
        return Drawn(sceneCenter: sceneCenter, nodes: ids.map { nodes[$0]! }, arrows: arrows)
    }

    static func arrow(_ from: Link.Vec3, _ to: Link.Vec3, _ kind: ArrowKind) -> Arrow? {
        to.sub(from).length() < 1e-9 ? nil : Arrow(from: from, to: to, kind: kind)
    }

    public static func drawn(_ e: A, _ frame: Link.Frame, _ sceneCenter: Link.Vec3) -> DrawnNode {
        let c = sceneCenter.add(frame.at(e.place))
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

extension Pairs.Pair {
    func part(_ sceneCenter: Link.Vec3) -> Pairs.Part {
        let a = Pairs.drawn(self.a, frame, sceneCenter)
        let bc = sceneCenter.add(frame.at(self.b.place))
        let b = Pairs.DrawnNode(id: self.b.id, center: bc, ticks: Link.turnTicks * self.a.ref.s)
        let arrows = [Pairs.arrow(b.center.sub(vec()), b.center, .start)].compactMap { $0 }
        return Pairs.Part(key: name, nodes: [a, b], arrows: arrows)
    }
}
