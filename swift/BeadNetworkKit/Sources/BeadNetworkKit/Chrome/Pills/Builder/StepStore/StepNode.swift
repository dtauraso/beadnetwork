import Observation

@MainActor
@Observable
final class StepNode {
    var file: Package.StepFile
    var amounts: [String: Package.AmountFile]
    private(set) var n = 0
    private(set) var steps: [Int: StepNode] = [:]
    @ObservationIgnored private(set) weak var parent: StepNode?
    @ObservationIgnored private(set) weak var before: StepNode?
    @ObservationIgnored private(set) weak var after: StepNode?

    init(_ s: Package.Step = Package.Step()) {
        file = s.file
        amounts = s.amounts
        order(s.steps.mapValues { StepNode($0) })
    }

    var own: Package.Step { Package.Step(file: file, amounts: amounts) }

    var value: Package.Step { Package.Step(file: file, amounts: amounts, steps: steps.mapValues(\.value)) }

    var turns: [Package.LinkRef] { file.turns ?? [] }

    var names: Set<Package.LinkRef> { Set(turns).union(amounts.values.map { Package.LinkRef(from: $0.from, to: $0.to) }) }

    var path: [Int] { parent.map { $0.path + [n] } ?? [] }

    var all: [StepNode] { [self] + steps.values.flatMap(\.all) }

    private func order(_ now: [Int: StepNode]) {
        var last: StepNode?
        for k in now.keys.sorted() {
            let s = now[k]!
            s.n = k
            s.parent = self
            s.before = last
            s.after = nil
            last?.after = s
            last = s
        }
        steps = now
    }

    func put(_ s: StepNode, at k: Int) {
        order(steps.merging([k: s]) { $1 })
    }

    func renumber(_ to: (Int) -> Int?) -> [StepNode] {
        var now: [Int: StepNode] = [:], gone: [StepNode] = []
        for (k, s) in steps {
            if let j = to(k) {
                now[j] = s
            } else {
                gone.append(s)
            }
        }
        order(now)
        return gone
    }

    func unhook() {
        before?.after = after
        after?.before = before
        parent?.steps[n] = nil
        parent = nil
        before = nil
        after = nil
    }

    func turn(_ ref: Package.LinkRef) {
        file.turns = turns.filter { $0 != ref } + [ref]
    }

    func drop(_ ref: Package.LinkRef) {
        file.turns?.removeAll { $0 == ref }
        amounts[StepStore.name(StepStore.Edge(from: ref.from, to: ref.to))] = nil
    }
}

extension StepNode {
    func step(_ p: [Int]) -> StepNode? {
        var at = self
        for k in p {
            guard let s = at.steps[k] else { return nil }
            at = s
        }
        return at
    }

    func numbers(_ p: [Int]) -> [Int] { step(p)?.steps.keys.sorted() ?? [] }

    func turns(_ p: [Int]) -> [Package.LinkRef] { step(p)?.turns ?? [] }

    func next(_ p: [Int]) -> [Int] {
        let level = Array(p.dropLast()), n = p.last ?? 1
        guard let s = step(level + [n]), s.steps.isEmpty else {
            return level + [n + 1]
        }
        var last = s
        while let a = last.after {
            if a.steps.isEmpty {
                return level + [a.n]
            }
            last = a
        }
        return level + [last.n + 1]
    }

    func world(_ p: [Int]) -> [[Int]] {
        [p] + numbers(p).flatMap { world(p + [$0]) }
    }
}
