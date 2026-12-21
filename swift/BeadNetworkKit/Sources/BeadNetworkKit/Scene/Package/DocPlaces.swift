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

    func before(_ from: String, _ to: String, near p: [Int]) -> String? {
        let up = (0...p.count).reversed().map { Array(p.prefix($0)) }
        for q in up + world(p) {
            if let x = nodes(at: q)[from]?.links.first(where: { $0.value.next?.contains(to) == true }) {
                return x.key
            }
        }
        return nil
    }

    func counted(_ from: String, _ to: String, near p: [Int], _ seen: Set<String>) -> Int {
        if let n = link(from, to, near: p)?.place {
            return n
        }
        guard let u = before(from, to, near: p), !seen.contains(u + "→" + from) else {
            return 1
        }
        return counted(u, from, near: p, seen.union([from + "→" + to])) + 1
    }

    public var needsFill: Bool {
        world([]).contains { p in nodes(at: p).values.contains { $0.links.values.contains { $0.place == nil || $0.chainedFrom != nil } } }
    }

    public mutating func fillPlaces() {
        for p in world([]) {
            for (to, n) in nodes(at: p) {
                for (from, f) in n.links {
                    if let u = f.chainedFrom {
                        editLink(u, from, near: p) { l in
                            if l.next?.contains(to) != true {
                                l.next = (l.next ?? []) + [to]
                            }
                        }
                    }
                }
            }
            editNodes(at: p) { nodes in
                for to in Array(nodes.keys) {
                    for from in nodes[to].map({ Array($0.links.keys) }) ?? [] {
                        nodes[to]?.links[from]?.chainedFrom = nil
                    }
                }
            }
        }
        for p in world([]) {
            var put: [(String, String, Int)] = []
            for (to, n) in nodes(at: p) {
                for (from, f) in n.links where f.place == nil {
                    put.append((from, to, counted(from, to, near: p, [])))
                }
            }
            editNodes(at: p) { nodes in
                for (from, to, k) in put {
                    nodes[to]?.links[from]?.place = k
                }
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
        let n = (link(u, from, near: p)?.place ?? 1) + 1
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
}
