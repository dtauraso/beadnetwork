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
    }

    public struct Drawn: Sendable, Hashable {
        public var sceneCenter: Link.Vec3
        public var nodes: [DrawnNode]
        public var arrows: [Arrow]

        public var centers: [String: Link.Vec3] {
            Dictionary(uniqueKeysWithValues: nodes.map { ($0.id, $0.center) })
        }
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

extension Pairs.State {
    func center(_ id: String, _ sceneCenter: Link.Vec3) -> Link.Vec3? {
        places[id].map { sceneCenter.add(frame.at($0)) }
    }

    public func drawn(_ sceneCenter: Link.Vec3) -> Pairs.Drawn {
        func arrow(_ from: Link.Vec3, _ to: Link.Vec3, _ kind: Pairs.ArrowKind) -> Pairs.Arrow? {
            to.sub(from).length() < 1e-9 ? nil : Pairs.Arrow(from: from, to: to, kind: kind)
        }
        var arrows: [Pairs.Arrow] = []
        for l in pairs {
            if let b = center(l.to, sceneCenter), let a = arrow(b.sub(vec(l)), b, .start) {
                arrows.append(a)
            }
        }
        for id in refs.keys.sorted(by: Pairs.byBytes) {
            guard let c = center(id, sceneCenter), let ref = refs[id] else {
                continue
            }
            let (phi, theta) = frame.refVecs(ref.s, Links.refTurn(ref))
            for v in [phi, theta] {
                if let a = arrow(c, c.add(v), .ref) {
                    arrows.append(a)
                }
            }
        }
        let nodes = places.keys.sorted(by: Pairs.byBytes).map { id in
            Pairs.DrawnNode(id: id, center: center(id, sceneCenter)!, ticks: Link.turnTicks * (refs[id]?.s ?? 0))
        }
        return Pairs.Drawn(sceneCenter: sceneCenter, nodes: nodes, arrows: arrows)
    }
}
