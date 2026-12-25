import Foundation

extension Builder {
    static let keyStepOpen = "stepOpen"
    static let keyTreeOpen = "treeOpen"

    public enum StepOp: Sendable {
        case add, copy, drop, earlier, later
    }
}

extension Builder.Steps {
    func full(_ inner: [Int]) -> [Int] { base + inner }

    var numbers: [Int] {
        let ns = doc.numbers(full(level))
        return ns.isEmpty ? [1] : ns
    }

    func headOf(_ step: Int) -> StepStore.Step {
        StepStore.Step(doc.step(full(level + [step]))?.file ?? Package.StepFile())
    }

    var stepShown: Int {
        let ns = numbers
        if ns.contains(shown) {
            return shown
        }
        return shown > ns[ns.count - 1] ? ns[ns.count - 1] : ns[0]
    }

    func stepOpen(_ step: Int) -> Bool { open[key(step)] ?? (step == stepShown) }

    func setStepOpen(_ step: Int, _ on: Bool) {
        guard step > 0 else { return }
        open[key(step)] = on
        ViewState.setFlag(scene.path, Builder.keyStepOpen, key(step), on)
    }

    func moveSteps(_ level: [Int], from first: Int, _ to: @escaping @Sendable (Int) -> Int?, new: (at: Int, step: Package.Step)? = nil) {
        let dir = Package.dir(scene.path, level)
        let change: @MainActor () throws -> Void = {
            try Package.renumber(dir, to)
            if let new {
                try Package.save(Package.stepDir(dir, new.at), nil, new.step)
            }
        }
        if let reload, holders.values.contains(where: { $0.count > level.count && $0.starts(with: level) && $0[level.count] >= first }) {
            let path = scene.path, open = full(self.level + [shown]), top = openTop
            reload {
                try change()
                Scenes.writeOpenStep(path, open)
                if top > 0 {
                    Scenes.writeOpenStep(path, Array(open.dropFirst()), top: top)
                }
            }
            return
        }
        write {
            try change()
            renumber(make(level), to, new: new)
        }
    }

    func dropEmpty(_ was: [StepNode]) {
        let empty = Set(was.map(\.path)).filter { $0.count > base.count && doc.turns($0).isEmpty && doc.numbers($0).isEmpty }
        for level in Set(empty.map { Array($0.dropLast()) }).sorted(by: { $0.count > $1.count }) {
            let ns = doc.numbers(level)
            var gone = Set(empty.filter { $0.dropLast() == level[...] }.compactMap(\.last))
            if gone.count == ns.count {
                gone.remove(ns[0])
            }
            if gone.isEmpty {
                continue
            }
            let drop = gone, left = ns.count - gone.count
            let to: @Sendable (Int) -> Int? = { n in drop.contains(n) ? nil : n - drop.filter { $0 < n }.count }
            var open = innerPath
            let i = level.count - base.count
            if open.count > i && open.prefix(i) == level.suffix(i) {
                open[i] = to(open[i]) ?? min(open[i], left)
                self.level = Array(open.dropLast())
                shown = open[open.count - 1]
            }
            moveSteps(level, from: drop.min()!, to)
            saveOpen()
        }
    }

    var innerPath: [Int] {
        var p = level
        let n = stepShown
        if n > 0 {
            p.append(n)
        }
        return p
    }

    var openPath: [Int] { full(innerPath) }

    func saveOpen() {
        Scenes.writeOpenStep(scene.path, openPath)
        if openTop > 0 {
            Scenes.writeOpenStep(scene.path, innerPath, top: openTop)
        }
    }

    func showStep(_ n: Int) {
        let was = stepShown
        if open[key(was)] == nil && was > 0 {
            setStepOpen(was, stepOpen(was))
        }
        if n == was && !closed {
            closed = true
            return
        }
        shown = n
        closed = false
        shown = stepShown
        if shown > 0 {
            setStepOpen(shown, true)
        }
        saveOpen()
    }

    static func cleanName(_ name: String, _ n: Int) -> String? {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty || name == "step \(n)" ? nil : name
    }

    func stepDirOp(_ op: Builder.StepOp, _ n: Int) {
        let r = stepOp(op, n)
        if !r.isEmpty {
            refused = r
        }
        saveOpen()
    }

    func stepOp(_ op: Builder.StepOp, _ n: Int) -> String {
        let lv = full(level)
        let ns = doc.numbers(lv)
        guard ns.contains(n) else {
            return "step \(n): there is no step \(n) here, so nothing changed"
        }
        switch op {
        case .earlier, .later:
            let by = op == .earlier ? -1 : 1
            let i = ns.firstIndex(of: n)! + by
            if i < 0 || i >= ns.count {
                return "step \(n) is already the \(by < 0 ? "first" : "last") step, so it stays"
            }
            let to = ns[i]
            shown = to
            closed = false
            moveSteps(lv, from: min(n, to), { $0 == n ? to : $0 == to ? n : $0 })
        case .add, .copy:
            shown = n + 1
            setStepOpen(n + 1, true)
            let new = op == .copy ? doc.step(lv + [n])?.value ?? Package.Step() : Package.Step()
            moveSteps(lv, from: n + 1, { $0 > n ? $0 + 1 : $0 }, new: (at: n + 1, step: new))
        case .drop:
            if ns.count == 1 {
                return "step \(n) is the only step, so it stays"
            }
            shown = n
            moveSteps(lv, from: n, { $0 == n ? nil : $0 > n ? $0 - 1 : $0 })
        }
        readTree()
        return ""
    }
}
