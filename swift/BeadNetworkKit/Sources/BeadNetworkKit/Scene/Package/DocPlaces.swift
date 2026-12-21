import Foundation

extension Package {
    public struct Placed: Sendable, Hashable {
        public var at: [Int]
        public var from: String
        public var to: String
    }
}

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

    func held(_ from: String, _ to: String, near p: [Int]) -> String? {
        found(from, to, near: p).map { q in
            from + "→" + to + " is already in " + (q.isEmpty ? "the scene" : "step " + q.map(String.init).joined(separator: "/")) + ", so a second one is not made"
        }
    }

    func link(_ from: String, _ to: String, near p: [Int]) -> Package.InFile? {
        found(from, to, near: p).flatMap { nodes(at: $0)[to]?.links[from] }
    }

    mutating func editLink(_ from: String, _ to: String, near p: [Int], _ f: (inout Package.InFile) -> Void) {
        guard let q = found(from, to, near: p) else {
            return
        }
        editNodes(at: q) { nodes in
            if var l = nodes[to]?.links[from] {
                f(&l)
                nodes[to]?.links[from] = l
            }
        }
    }

    public mutating func renumber(after from: String, _ to: String, place n: Int, near p: [Int], _ seen: Set<String> = []) {
        let name = from + "→" + to
        if seen.contains(name) {
            return
        }
        for c in link(from, to, near: p)?.next ?? [] {
            editLink(to, c, near: p) { $0.place = n + 1 }
            renumber(after: to, c, place: n + 1, near: p, seen.union([name]))
        }
    }

    public mutating func unlink(_ from: String, _ to: String, near p: [Int]) {
        guard let q = found(from, to, near: p) else {
            return
        }
        let next = nodes(at: q)[to]?.links[from]?.next ?? []
        editNodes(at: q) { nodes in Package.apply(&nodes, .unpair(from: from, to: to)) }
        unhook(from, to, near: p)
        for c in next {
            editLink(to, c, near: p) { $0.place = 1 }
            renumber(after: to, c, place: 1, near: p)
        }
    }

    mutating func unhook(_ from: String, _ to: String, near p: [Int]) {
        let up = (0...p.count).reversed().map { Array(p.prefix($0)) }
        for q in up + world(p) {
            editNodes(at: q) { nodes in
                for x in nodes[from].map({ Array($0.links.keys) }) ?? [] {
                    let kept = nodes[from]?.links[x]?.next?.filter { $0 != to } ?? []
                    nodes[from]?.links[x]?.next = kept.isEmpty ? nil : kept
                }
            }
        }
    }

    public mutating func chain(_ from: String, _ to: String, after u: String, near p: [Int]) {
        unhook(from, to, near: p)
        editLink(u, from, near: p) { $0.next = ($0.next ?? []) + [to] }
        let n = (link(u, from, near: p)?.place ?? 0) + 1
        editLink(from, to, near: p) { $0.place = n }
        renumber(after: from, to, place: n, near: p)
    }

    public func linksTouching(_ id: String, near p: [Int]) -> [(String, String)] {
        let up = (0...p.count).reversed().map { Array(p.prefix($0)) }
        var out: [(String, String)] = []
        for q in up + world(p) {
            for (to, n) in nodes(at: q) {
                for from in n.links.keys where from == id || to == id {
                    out.append((from, to))
                }
            }
        }
        return out
    }

    public var byPlace: [Int: [Package.Placed]] {
        var out: [Int: [Package.Placed]] = [:]
        for p in world([]) {
            for (to, n) in nodes(at: p) {
                for (from, f) in n.links {
                    out[f.place, default: []].append(Package.Placed(at: p, from: from, to: to))
                }
            }
        }
        return out
    }
}
