import Foundation

extension Package.Doc {
    func pathsBelow(_ p: [Int]) -> [[Int]] {
        numbers(p).flatMap { n in [p + [n]] + pathsBelow(p + [n]) }
    }

    func world(_ p: [Int]) -> [[Int]] {
        p.isEmpty ? [[]] + pathsBelow([]) : pathsBelow([]).filter { $0.first == p.first }
    }

    func found(_ from: String, _ to: String, near p: [Int]) -> [Int]? {
        let up = (0...p.count).reversed().map { Array(p.prefix($0)) }
        return (up + world(p)).first { nodes(at: $0)[to]?.links[from] != nil }
    }

    func counted(_ from: String, _ to: String, at p: [Int], _ seen: Set<String>) -> Int {
        guard let f = nodes(at: p)[to]?.links[from] else { return 1 }
        if let n = f.place { return n }
        guard let u = f.chainedFrom, !seen.contains(u + "→" + from), let q = found(u, from, near: p) else { return 1 }
        return counted(u, from, at: q, seen.union([from + "→" + to])) + 1
    }

    public var placesMissing: Bool {
        world([]).contains { p in nodes(at: p).values.contains { $0.links.values.contains { $0.place == nil } } }
    }

    public mutating func fillPlaces() {
        for p in world([]) {
            var put: [(String, String, Int)] = []
            for (to, n) in nodes(at: p) {
                for (from, f) in n.links where f.place == nil {
                    put.append((from, to, counted(from, to, at: p, [])))
                }
            }
            editNodes(at: p) { nodes in
                for (from, to, k) in put {
                    nodes[to]?.links[from]?.place = k
                }
            }
        }
    }

    public mutating func renumber(after from: String, _ to: String, place n: Int, world p: [Int], _ seen: Set<String> = []) {
        let name = from + "→" + to
        if seen.contains(name) {
            return
        }
        var next: Set<String> = []
        for q in world(p) {
            editNodes(at: q) { nodes in
                for c in Array(nodes.keys) where nodes[c]?.links[to]?.chainedFrom == from {
                    nodes[c]?.links[to]?.place = n + 1
                    next.insert(c)
                }
            }
        }
        for c in next {
            renumber(after: to, c, place: n + 1, world: p, seen.union([name]))
        }
    }

    public mutating func dropped(_ from: String, _ to: String, world p: [Int]) {
        if found(from, to, near: p) != nil {
            return
        }
        var starts: Set<String> = []
        for q in world(p) {
            editNodes(at: q) { nodes in
                for c in Array(nodes.keys) where nodes[c]?.links[to]?.chainedFrom == from {
                    nodes[c]?.links[to]?.place = 1
                    starts.insert(c)
                }
            }
        }
        for c in starts {
            renumber(after: to, c, place: 1, world: p)
        }
    }

    public func linksOut(_ id: String, world p: [Int]) -> Set<String> {
        Set(world(p).flatMap { q in nodes(at: q).filter { $0.value.links[id] != nil }.map(\.key) })
    }
}
