import Foundation

extension Package.Doc {
    mutating func convertOld() {
        for p in nodes.isEmpty ? numbers([]).map({ [$0] }) : [[]] where numbers(p).isEmpty && !(p.isEmpty && Package.refs(nodes).isEmpty) {
            edit(p + [1]) { $0.file.turns = nil }
        }
        for p in pathsBelow([]) where step(p)?.file.turns == nil {
            let refs = numbers(p).isEmpty ? world(Array(p.dropLast())).flatMap { Package.refs(nodes(at: $0)) { $0.place == p.last } } : []
            edit(p) { $0.file.turns = refs }
        }
        for base in nodes.isEmpty ? numbers([]).map({ [$0] }) : [[]] {
            fillFollowers(base)
        }
    }

    mutating func fillFollowers(_ base: [Int]) {
        var had: Set<Package.LinkRef> = [], old: Set<Package.LinkRef> = []
        editLinks(near: base) { r, f in
            if f.followers == nil {
                old.insert(r)
                f.followers = (f.next ?? []).map { Package.LinkRef(from: r.to, to: $0) }
            }
            f.next = nil
            f.place = nil
            had.formUnion(f.followers ?? [])
        }
        for p in pathsBelow(base) where step(p, by: -1) != p {
            for r in turns(p) where old.contains(r) && !had.contains(r) {
                guard let up = turns(step(p, by: -1)).first(where: { $0.to == r.from }) else {
                    continue
                }
                had.insert(r)
                editLinks(near: base) { u, f in
                    if u == up {
                        f.followers = (f.followers ?? []) + [r]
                    }
                }
            }
        }
    }
}

extension Package {
    static func refs(_ nodes: [String: Node], _ keep: (InFile) -> Bool = { _ in true }) -> [LinkRef] {
        nodes.flatMap { to, n in n.links.filter { keep($0.value) }.keys.map { LinkRef(from: $0, to: to) } }
            .sorted { ($0.from, $0.to) < ($1.from, $1.to) }
    }
}
