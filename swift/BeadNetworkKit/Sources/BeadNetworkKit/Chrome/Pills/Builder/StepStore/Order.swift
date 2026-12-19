import Foundation

extension StepStore {
    public struct Graph: Sendable, Hashable {
        public var path: [Int]
        public var label: String
        public var chains: [[String]] = []
        public var free: [String] = []
    }

    static func byNumber(_ a: String, _ b: String) -> Bool {
        switch (Int(a), Int(b)) {
        case let (x?, y?): return x < y
        default: return a < b
        }
    }

    static func edges(_ doc: Package.Doc, _ p: [Int]) -> [(from: String, to: String)] {
        doc.nodes(at: p).flatMap { to, n in n.links.keys.map { (from: $0, to: to) } }
            .sorted { $0.from != $1.from ? byNumber($0.from, $1.from) : byNumber($0.to, $1.to) }
    }

    static func chains(_ es: [(from: String, to: String)]) -> [[String]] {
        var ins: [String: Int] = [:]
        var outs: [String: [String]] = [:]
        for e in es {
            ins[e.to, default: 0] += 1
            outs[e.from, default: []].append(e.to)
        }
        let through = { (n: String) in ins[n] == 1 && outs[n]?.count == 1 }
        var used: Set<String> = []
        var out: [[String]] = []
        func walk(_ from: String, _ to: String) {
            var c = [from, to]
            used.insert(from + ">" + to)
            while let last = c.last, last != from, through(last), let next = outs[last]?.first {
                used.insert(last + ">" + next)
                c.append(next)
            }
            out.append(c)
        }
        for e in es where !through(e.from) {
            walk(e.from, e.to)
        }
        for e in es where !used.contains(e.from + ">" + e.to) {
            walk(e.from, e.to)
        }
        return out
    }

    public static func graph(_ doc: Package.Doc, _ p: [Int]) -> Graph {
        let es = edges(doc, p)
        let linked = Set(es.flatMap { [$0.from, $0.to] })
        let top = p.first.map { doc.nodes(at: [$0]) } ?? [:]
        let nodes = top.filter { !$0.value.file.kind.isEmpty }.keys
        return Graph(path: p, label: label(doc.step(p), p.last ?? 0), chains: chains(es),
                     free: nodes.filter { !linked.contains($0) }.sorted(by: byNumber))
    }

    public static func lines(_ c: [String]) -> [String] {
        stride(from: 0, to: c.count, by: 3).map { i in
            let part = c[i..<min(i + 3, c.count)].joined(separator: " → ")
            let more = i + 3 < c.count ? " →" : ""
            return i == 0 ? part + more : "      → " + part + more
        }
    }

    public static func graphs(_ doc: Package.Doc, _ p: [Int]) -> [Graph] {
        [graph(doc, p)] + doc.numbers(p).map { graph(doc, p + [$0]) }
    }
}
