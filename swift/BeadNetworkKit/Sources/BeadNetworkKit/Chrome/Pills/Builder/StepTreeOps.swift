import Foundation

extension Builder.Model {
    func treeStepOp(_ op: Builder.TreeOp, _ p: [Int]) {
        if op == .drop, let only = steps.onlyInner(p) {
            for (name, at) in steps.holders where at.starts(with: only) {
                hold(name, Array(only.dropLast()))
            }
        }
        steps.treeStepOp(op, p)
    }
}

extension Builder.Steps {
    func treeStepOp(_ op: Builder.TreeOp, _ p: [Int]) {
        if p.isEmpty {
            return
        }
        if openTop > 0 && p.count == 1 && op != .inner {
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
        let tops = doc.numbers([])
        let open = openTop
        let j = k + (op == .earlier ? -1 : op == .later ? 1 : 0)
        if j < 1 || j > tops.count {
            refused = "step \(k) is already the \(j < 1 ? "first" : "last") step, so it stays"
            return
        }
        if op == .drop && tops.count < 2 {
            refused = "step \(k) is the only step, so it stays"
            return
        }
        let to: @Sendable (Int) -> Int?
        switch op {
        case .drop:
            to = { $0 == k ? nil : $0 > k ? $0 - 1 : $0 }
        case .earlier, .later:
            to = { $0 == k ? j : $0 == j ? k : $0 }
        default:
            to = { $0 > k ? $0 + 1 : $0 }
        }
        let path = scene.path
        let change: @MainActor () throws -> Void = {
            try Package.renumber(path, to)
            if op == .add || op == .copy {
                try Package.copyStep(path, k, to: k + 1, inner: op == .copy)
            }
        }
        guard let now = to(open) else {
            openTop([max(1, open - 1)], change)
            return
        }
        if now == open && k != open {
            write {
                try change()
                let new = op == .add || op == .copy ? (at: k + 1, step: try Package.readStep(Package.stepDir(path, k + 1), nodes: false)) : nil
                renumber(doc, to, new: new)
            }
            readTree()
            return
        }
        var p = openPath
        p[0] = now
        openTop(p, change)
    }
}
