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

    public mutating func unlink(_ from: String, _ to: String, near p: [Int]) {
        guard let q = found(from, to, near: p) else {
            return
        }
        let ref = Package.LinkRef(from: from, to: to), next = followers(ref, near: p), later = chain(after: ref, near: p)
        let steps = world(p).filter { turns($0).contains(ref) }
        for level in Set(steps.map { Array($0.dropLast()) }) {
            shift(later, by: -1, in: level)
        }
        for s in steps {
            edit(s) { $0.file.turns?.removeAll { $0 == ref } }
        }
        unhook(ref, for: next, near: p)
        editNodes(at: q) { Package.unpair(&$0, from, to) }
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
