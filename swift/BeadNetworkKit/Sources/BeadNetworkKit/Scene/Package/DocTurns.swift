import Foundation

extension Package.Doc {
    func turns(_ step: [Int]) -> [Package.LinkRef] { self.step(step)?.file.turns ?? [] }

    func stepAfter(_ p: [Int]) -> [Int] {
        let level = Array(p.dropLast()), n = p.last ?? 0
        return level + [numbers(level).first { $0 > n } ?? n + 1]
    }

    mutating func drop(_ ref: Package.LinkRef, from steps: [[Int]]) {
        for p in steps where turns(p).contains(ref) {
            edit(p) { $0.file.turns?.removeAll { $0 == ref } }
        }
    }

    mutating func turn(_ ref: Package.LinkRef, in step: [Int]) {
        let level = Array(step.dropLast())
        drop(ref, from: numbers(level).map { level + [$0] })
        edit(step) { $0.file.turns = ($0.file.turns ?? []) + [ref] }
    }

    func links(_ step: [Int]) -> [Link.Link] {
        let at = holders(near: step).map { nodes(at: $0) }
        return turns(step).compactMap { r in
            at.lazy.compactMap { $0[r.to]?.links[r.from] }.first.map { Link.Link(from: r.from, to: r.to, file: $0) }
        }
    }

    mutating func fillTurns() {
        for p in nodes.isEmpty ? numbers([]).map({ [$0] }) : [[]] where numbers(p).isEmpty && !(p.isEmpty && Package.refs(nodes).isEmpty) {
            edit(p + [1]) { $0.file.turns = nil }
        }
        for p in pathsBelow([]) where step(p)?.file.turns == nil {
            let refs = numbers(p).isEmpty ? world(Array(p.dropLast())).flatMap { Package.refs(nodes(at: $0)) { $0.place == p.last } } : []
            edit(p) { $0.file.turns = refs }
        }
    }
}

extension Package {
    static func refs(_ nodes: [String: Node], _ keep: (InFile) -> Bool = { _ in true }) -> [LinkRef] {
        nodes.flatMap { to, n in n.links.filter { keep($0.value) }.keys.map { LinkRef(from: $0, to: to) } }
            .sorted { ($0.from, $0.to) < ($1.from, $1.to) }
    }
}
