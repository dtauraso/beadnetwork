import Foundation

extension Builder.Model {
    func stepPath(_ step: Int) -> [Int] { StepStore.levelPath(steps.disk.level) + [step] }

    func stepDir(_ p: [Int]) -> URL? { steps.disk.root.map { StepStore.pathDir($0, p) } }

    public func readAmounts() {
        amts = [:]
        leaves = []
        guard let root = steps.disk.root else { return }
        leaves = StepStore.leaves(root)
        for p in leaves {
            amts[StepStore.pathKey(p)] = StepStore.readAmounts(StepStore.pathDir(root, p))
        }
    }

    public func isParent(_ p: [Int]) -> Bool {
        leaves.contains { $0.count > p.count && Array($0.prefix(p.count)) == p }
    }

    public func stepIsParent(_ step: Int) -> Bool { isParent(stepPath(step)) }

    func amountAt(_ p: [Int], _ e: StepStore.Edge) -> Builder.Amount {
        amts[StepStore.pathKey(p)]?[e] ?? Builder.Amount()
    }

    public func amountOf(_ step: Int, _ l: Link.Link) -> Builder.Amount? {
        let p = stepPath(step)
        if isParent(p) {
            return nil
        }
        return amountAt(p, StepStore.Edge(from: l.from, to: l.to))
    }

    func refuseStep(_ step: Int) -> String {
        "step \(step) holds inner steps, so it holds no amounts of its own; open an inner step to change them"
    }

    func setAmount(_ p: [Int], _ e: StepStore.Edge, _ a: Builder.Amount) {
        amts[StepStore.pathKey(p), default: [:]][e] = a
        if !leaves.contains(p) {
            leaves.append(p)
            leaves.sort { $0.lexicographicallyPrecedes($1) }
        }
        guard let dir = stepDir(p) else { return }
        do {
            try StepStore.writeAmount(dir, e, a)
        } catch {
            refused = "step \(StepStore.pathKey(p)) \(e.from)→\(e.to): \(error)"
        }
    }

    public func removeEdges(_ drop: (StepStore.Edge) -> Bool) {
        for p in leaves {
            let key = StepStore.pathKey(p)
            for e in (amts[key] ?? [:]).keys where drop(e) {
                amts[key]?[e] = nil
                guard let dir = stepDir(p) else { continue }
                do {
                    try StepStore.removeAmount(dir, e)
                } catch {
                    refused = "step \(key) \(e.from)→\(e.to): \(error)"
                }
            }
        }
    }
}
