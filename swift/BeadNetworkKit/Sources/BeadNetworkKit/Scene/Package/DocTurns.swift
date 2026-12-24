import Foundation

extension Package.Doc {
    func turns(_ step: [Int]) -> [Package.LinkRef] { self.step(step)?.file.turns ?? [] }

    func leafSteps(_ level: [Int]) -> [Int] { numbers(level).filter { numbers(level + [$0]).isEmpty } }

    func step(_ p: [Int], by k: Int) -> [Int] {
        let level = Array(p.dropLast()), n = p.last ?? 1
        let ns = leafSteps(level)
        guard let i = ns.firstIndex(of: n) else {
            return level + [max(1, n + k)]
        }
        let j = max(0, i + k)
        return level + [j < ns.count ? ns[j] : (numbers(level).last ?? 0) + j - ns.count + 1]
    }

    mutating func turn(_ ref: Package.LinkRef, in step: [Int]) {
        edit(step) { $0.file.turns = ($0.file.turns ?? []).filter { $0 != ref } + [ref] }
    }

    mutating func drop(_ ref: Package.LinkRef, from step: [Int]) {
        edit(step) { $0.file.turns?.removeAll { $0 == ref } }
    }

    mutating func shift(_ refs: [Package.LinkRef], by k: Int, in level: [Int]) {
        let from = numbers(level).map { level + [$0] }
        let moves = refs.flatMap { r in from.filter { turns($0).contains(r) }.map { (r, $0, step($0, by: k)) } }
        for (r, p, q) in moves where p != q {
            let name = r.from + "To" + r.to
            let amount = step(p)?.amounts[name]
            drop(r, from: p)
            edit(p) { $0.amounts[name] = nil }
            turn(r, in: q)
            edit(q) { $0.amounts[name] = amount }
        }
    }
}
