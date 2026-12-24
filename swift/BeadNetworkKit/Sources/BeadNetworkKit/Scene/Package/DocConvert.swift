import Foundation

extension Package.Doc {
    mutating func convertOld() {
        let bases = nodes.isEmpty ? numbers([]).map { [$0] } : [[]]
        for p in bases where numbers(p).isEmpty && !(p.isEmpty && Package.refs(nodes).isEmpty) {
            edit(p + [1]) { $0.file.turns = nil }
        }
        for base in bases {
            for p in pathsBelow(base) where step(p)?.file.turns == nil {
                let refs = numbers(p).isEmpty ? world(base).flatMap { Package.refs(nodes(at: $0)) { $0.place == p.last } } : []
                edit(p) { $0.file.turns = refs }
            }
            fillFollowers(base)
        }
        for p in bases where step(p) != nil && step(p)?.file.turns == nil {
            edit(p) { $0.file.turns = [] }
        }
    }

    mutating func editLinks(_ base: [Int], _ change: (Package.LinkRef, inout Package.InFile) -> Void) {
        for q in world(base) {
            editNodes(at: q) { nodes in
                for to in Array(nodes.keys) {
                    for from in Array(nodes[to]!.links.keys) {
                        change(Package.LinkRef(from: from, to: to), &nodes[to]!.links[from]!)
                    }
                }
            }
        }
    }

    mutating func fillFollowers(_ base: [Int]) {
        var had: Set<Package.LinkRef> = [], old: Set<Package.LinkRef> = []
        editLinks(base) { r, f in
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
                editLinks(base) { u, f in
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
