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
}
