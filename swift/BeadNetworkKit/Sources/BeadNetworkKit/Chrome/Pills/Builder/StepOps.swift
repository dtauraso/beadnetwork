import Foundation

extension Builder {
    static let keyStepOpen = "stepOpen"
    static let keyTreeOpen = "treeOpen"

    public enum StepOp: Sendable {
        case add, copy, drop, earlier, later
    }

    public struct Steps: Sendable {
        public var level: [Int] = []
        public var openTop = 0
        public var shown = 0
        public var closed = false
        public var open: [String: Bool] = [:]

        var base: [Int] { openTop > 0 ? [openTop] : [] }

        func key(_ step: Int) -> String { StepStore.pathKey(base + level + [step]) }
    }
}

extension Builder.Model {
    static func loadSteps(_ scene: Startup.Scene) -> Builder.Steps {
        var st = Builder.Steps()
        st.openTop = scene.top
        var p = Scenes.openStepPath(scene.path)
        if st.openTop > 0 {
            if p.count > 1 && p[0] == st.openTop {
                p.removeFirst()
            } else {
                p = Scenes.openStepPath(scene.path, top: st.openTop)
            }
        }
        if let last = p.last, scene.live.doc.step(st.base + p) != nil {
            st.level = Array(p.dropLast())
            st.shown = last
        }
        st.open = ViewState.flags(scene.path, Builder.keyStepOpen)
        return st
    }

    var doc: Package.Doc { scene.live.doc }

    func full(_ inner: [Int]) -> [Int] { steps.base + inner }

    var numbers: [Int] {
        let ns = doc.numbers(full(steps.level))
        return ns.isEmpty ? [1] : ns
    }

    func headOf(_ step: Int) -> StepStore.Step {
        StepStore.Step(doc.step(full(steps.level + [step]))?.file ?? Package.StepFile())
    }

    public var stepShown: Int {
        let ns = numbers
        if ns.contains(steps.shown) {
            return steps.shown
        }
        return steps.shown > ns[ns.count - 1] ? ns[ns.count - 1] : ns[0]
    }

    public func stepOpen(_ step: Int) -> Bool { steps.open[steps.key(step)] ?? (step == stepShown) }

    func setStepOpen(_ step: Int, _ on: Bool) {
        guard step > 0 else { return }
        steps.open[steps.key(step)] = on
        ViewState.setFlag(scene.path, Builder.keyStepOpen, steps.key(step), on)
    }

    public func rereadSteps() {
        readAmounts()
        readTree()
        syncPairs()
    }

    var innerPath: [Int] {
        var p = steps.level
        let n = stepShown
        if n > 0 {
            p.append(n)
        }
        return p
    }

    var openPath: [Int] { full(innerPath) }

    func saveOpen() {
        Scenes.writeOpenStep(scene.path, openPath)
        if steps.openTop > 0 {
            Scenes.writeOpenStep(scene.path, innerPath, top: steps.openTop)
        }
    }

    public func showStep(_ n: Int) {
        let was = stepShown
        if steps.open[steps.key(was)] == nil && was > 0 {
            setStepOpen(was, stepOpen(was))
        }
        if n == was && !steps.closed {
            steps.closed = true
            return
        }
        steps.shown = n
        steps.closed = false
        steps.shown = stepShown
        if steps.shown > 0 {
            setStepOpen(steps.shown, true)
        }
        saveOpen()
    }

    static func cleanName(_ name: String, _ n: Int) -> String? {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty || name == "step \(n)" ? nil : name
    }

    public func nameStep(_ n: Int, _ name: String) {
        namePath(full(steps.level + [n]), name)
    }

    public func stepDirOp(_ op: Builder.StepOp, _ n: Int) {
        let r = stepOp(op, n)
        if !r.isEmpty {
            refused = r
        }
        saveOpen()
    }

    func stepOp(_ op: Builder.StepOp, _ n: Int) -> String {
        let lv = full(steps.level)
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
            scene.live.edit { $0.editKids(lv) { Package.swap(&$0, n, to) } }
            steps.shown = to
            steps.closed = false
        case .add, .copy:
            scene.live.edit { d in
                d.editKids(lv) { kids in
                    let copy = op == .copy ? kids[n] ?? Package.Step() : Package.Step()
                    Package.shift(&kids, after: n, by: 1)
                    kids[n + 1] = copy
                }
            }
            steps.shown = n + 1
            setStepOpen(n + 1, true)
        case .drop:
            if ns.count == 1 {
                return "step \(n) is the only step, so it stays"
            }
            scene.live.edit { d in
                d.editKids(lv) { kids in
                    kids[n] = nil
                    Package.shift(&kids, after: n, by: -1)
                }
            }
            steps.shown = n
        }
        rereadSteps()
        return ""
    }
}
