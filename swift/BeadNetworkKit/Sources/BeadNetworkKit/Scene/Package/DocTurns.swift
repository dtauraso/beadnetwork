import Foundation

extension Package.Doc {
    func turns(_ step: [Int]) -> [Package.LinkRef] { self.step(step)?.file.turns ?? [] }

    func step(_ p: [Int], by k: Int) -> [Int] {
        let level = Array(p.dropLast()), n = p.last ?? 1
        let ns = numbers(level).filter { numbers(level + [$0]).isEmpty }
        guard let i = ns.firstIndex(of: n) else {
            return level + [max(1, n + k)]
        }
        let j = max(0, i + k)
        return level + [j < ns.count ? ns[j] : (numbers(level).last ?? 0) + j - ns.count + 1]
    }

    func followers(_ ref: Package.LinkRef, near p: [Int]) -> [Package.LinkRef] {
        found(ref.from, ref.to, near: p).flatMap { nodes(at: $0)[ref.to]?.links[ref.from]?.followers } ?? []
    }

    func chain(after ref: Package.LinkRef, near p: [Int]) -> [Package.LinkRef] {
        var out: [Package.LinkRef] = [], todo = [ref]
        while let r = todo.popLast() {
            let new = followers(r, near: p).filter { $0 != ref && !out.contains($0) }
            out += new
            todo += new
        }
        return out
    }

    mutating func shift(_ refs: [Package.LinkRef], by k: Int, in level: [Int]) {
        let from = numbers(level).map { level + [$0] }
        let moves = refs.flatMap { r in from.filter { turns($0).contains(r) }.map { (r, $0, step($0, by: k)) } }
        for (r, p, q) in moves where p != q {
            let name = r.from + "To" + r.to
            let amount = step(p)?.amounts[name]
            edit(p) { s in
                s.file.turns?.removeAll { $0 == r }
                s.amounts[name] = nil
            }
            edit(q) { s in
                s.file.turns = (s.file.turns ?? []).filter { $0 != r } + [r]
                s.amounts[name] = amount
            }
        }
    }

    mutating func editLinks(near p: [Int], _ change: (Package.LinkRef, inout Package.InFile) -> Void) {
        for q in Set(holders(near: p)) {
            editNodes(at: q) { nodes in
                for to in Array(nodes.keys) {
                    for from in Array(nodes[to]!.links.keys) {
                        change(Package.LinkRef(from: from, to: to), &nodes[to]!.links[from]!)
                    }
                }
            }
        }
    }

    mutating func unhook(_ ref: Package.LinkRef, for new: [Package.LinkRef], near p: [Int]) {
        editLinks(near: p) { _, f in
            if let i = f.followers?.firstIndex(of: ref) {
                f.followers?.replaceSubrange(i...i, with: new)
            }
        }
    }

    mutating func link(_ l: Link.Link, after up: Package.LinkRef?, in step: [Int], base: [Int]) {
        let ref = Package.LinkRef(from: l.from, to: l.to), level = Array(step.dropLast())
        if found(l.from, l.to, near: step) == nil {
            editNodes(at: base) { $0[l.to, default: Package.Node()].links[l.from] = l.file }
        }
        let steps = numbers(level).filter { numbers(level + [$0]).isEmpty }
        let was = steps.first { turns(level + [$0]).contains(ref) }
        if let i = was.flatMap({ steps.firstIndex(of: $0) }) {
            let j = steps.firstIndex(of: step.last ?? 1) ?? steps.count
            shift([ref] + chain(after: ref, near: step), by: j - i, in: level)
        } else {
            edit(step) { $0.file.turns = ($0.file.turns ?? []) + [ref] }
        }
        unhook(ref, for: [], near: step)
        guard let up else {
            return
        }
        let later = followers(up, near: step).filter { $0.from == ref.to }
        shift(later.flatMap { [$0] + chain(after: $0, near: step) }, by: 1, in: level)
        editLinks(near: step) { r, f in
            if r == up {
                f.followers = (f.followers ?? []).filter { !later.contains($0) } + [ref]
            } else if r == ref {
                f.followers = (f.followers ?? []) + later
            }
        }
    }

    func links(_ step: [Int]) -> [Link.Link] {
        let at = holders(near: step).map { nodes(at: $0) }
        return turns(step).compactMap { r in
            at.lazy.compactMap { $0[r.to]?.links[r.from] }.first.map { Link.Link(from: r.from, to: r.to, file: $0) }
        }
    }
}
