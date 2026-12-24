import Foundation

extension Package.Doc {
    func pathsBelow(_ p: [Int]) -> [[Int]] {
        numbers(p).flatMap { n in [p + [n]] + pathsBelow(p + [n]) }
    }

    func world(_ p: [Int]) -> [[Int]] {
        p.isEmpty ? [[]] + pathsBelow([]) : pathsBelow([]).filter { $0.first == p.first }
    }

    func holders(near p: [Int]) -> [[Int]] {
        (0...p.count).reversed().map { Array(p.prefix($0)) } + world(p)
    }

    func found(_ from: String, _ to: String, near p: [Int]) -> [Int]? {
        holders(near: p).first { nodes(at: $0)[to]?.links[from] != nil }
    }

    func held(_ from: String, _ to: String, near p: [Int]) -> String? {
        found(from, to, near: p).map { q in
            from + "→" + to + " is already in " + (q.isEmpty ? "the scene" : "step " + q.map(String.init).joined(separator: "/")) + ", so a second one is not made"
        }
    }

    public mutating func unlink(_ from: String, _ to: String, near p: [Int]) {
        guard let q = found(from, to, near: p) else {
            return
        }
        editNodes(at: q) { nodes in Package.apply(&nodes, .unpair(from: from, to: to)) }
        drop(Package.LinkRef(from: from, to: to), from: world(p))
    }

    public func linksTouching(_ id: String, near p: [Int]) -> [(String, String)] {
        var out: [(String, String)] = []
        for q in holders(near: p) {
            for (to, n) in nodes(at: q) {
                for from in n.links.keys where from == id || to == id {
                    out.append((from, to))
                }
            }
        }
        return out
    }
}
