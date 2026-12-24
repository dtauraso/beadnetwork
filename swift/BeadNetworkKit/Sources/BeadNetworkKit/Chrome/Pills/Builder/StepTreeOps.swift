import Foundation

extension Builder.Model {
    public func treeStepOp(_ op: Builder.TreeOp, _ p: [Int]) {
        stopPlay()
        if p.isEmpty {
            return
        }
        if steps.openTop > 0 && p.count == 1 && op != .inner {
            topStepOp(op, p[0])
            return
        }
        if crosses(p) {
            refused = "step \(StepStore.pathKey(p)) is inside top step \(p[0]); open that one first"
            return
        }
        switch op {
        case .inner:
            treeGo(addInner(p))
        case .drop where dropLevel(p):
            break
        default:
            treeGo(p)
            let dirOp: [Builder.TreeOp: Builder.StepOp] = [.add: .add, .copy: .copy, .drop: .drop, .earlier: .earlier, .later: .later]
            if let d = dirOp[op] {
                stepDirOp(d, p[p.count - 1])
            }
        }
        saveOpen()
    }

    func topStepOp(_ op: Builder.TreeOp, _ k: Int) {
        guard reload != nil else {
            refused = "this scene cannot change its top steps: it was opened with no tree root to reload from"
            return
        }
        let tops = Scenes.topSteps(doc)
        var open = steps.openTop
        let j = k + (op == .earlier ? -1 : op == .later ? 1 : 0)
        if j < 1 || j > tops.count {
            refused = "step \(k) is already the \(j < 1 ? "first" : "last") step, so it stays"
            return
        }
        if op == .drop && tops.count < 2 {
            refused = "step \(k) is the only step, so it stays"
            return
        }
        let live = scene.live
        switch op {
        case .add, .copy:
            live.edit { d in
                var c = d.steps[k] ?? Package.Step()
                if op == .add {
                    c.steps = [1: Package.Step(file: Package.StepFile(turns: Package.refs(c.nodes)))]
                }
                Package.shift(&d.steps, after: k, by: 1)
                d.steps[k + 1] = c
            }
            live.renumberTops { $0 > k ? $0 + 1 : $0 }
            if open > k {
                open += 1
            }
        case .drop:
            live.edit { d in
                d.steps[k] = nil
                Package.shift(&d.steps, after: k, by: -1)
            }
            live.renumberTops { $0 == k ? nil : $0 > k ? $0 - 1 : $0 }
            if k == open {
                openTop([max(1, open - 1)])
                return
            }
            if k < open {
                open -= 1
            }
        case .earlier, .later:
            live.edit { Package.swap(&$0.steps, k, j) }
            live.renumberTops { $0 == k ? j : $0 == j ? k : $0 }
            if open == k {
                open = j
            } else if open == j {
                open = k
            }
        case .inner:
            break
        }
        if open == steps.openTop {
            readTree()
            return
        }
        var p = openPath
        p[0] = open
        openTop(p)
    }
}
