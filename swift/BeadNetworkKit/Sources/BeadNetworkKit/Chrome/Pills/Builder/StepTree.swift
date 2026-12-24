import Foundation

extension Builder {
    public enum TreeOp: Sendable {
        case add, inner, copy, drop, earlier, later
    }
}

extension Builder.Steps {
    func readTree() {
        let here = openPath
        if treeFind.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            tree = StepStore.tree(doc, ViewState.flags(scene.path, Builder.keyTreeOpen), here: here)
        } else {
            tree = StepStore.findTree(doc, treeFind, here: here)
        }
    }

    func pathName(_ p: [Int]) -> String { doc.step(p)?.file.name ?? "" }

    func namePath(_ p: [Int], _ name: String) {
        guard let last = p.last else { return }
        let name = Self.cleanName(name, last)
        changeSteps { $0.edit(p) { $0.file.name = name } }
        readTree()
    }

    func toggleTreeFold(_ p: [Int]) {
        if let r = tree.first(where: { $0.path == p }) {
            ViewState.setFlag(scene.path, Builder.keyTreeOpen, StepStore.pathKey(p), !r.open)
        }
        readTree()
    }

    func crosses(_ p: [Int]) -> Bool { openTop > 0 && (p.isEmpty || p[0] != openTop) }

    func treeOpen(_ p: [Int]) {
        if p == openPath {
            showStep(stepShown)
            return
        }
        if crosses(p) {
            crossTo(p)
            return
        }
        treeGo(p)
        saveOpen()
    }

    func treeGo(_ p: [Int]) {
        var inner = openTop > 0 ? Array(p.dropFirst()) : p
        if inner.isEmpty {
            inner = Scenes.openStepPath(scene.path, top: openTop)
        }
        if inner.isEmpty || doc.step(full(inner)) == nil {
            inner = [1]
        }
        level = Array(inner.dropLast())
        shown = inner[inner.count - 1]
        closed = false
        rereadSteps()
    }

    func crossTo(_ p: [Int]) {
        guard reload != nil else {
            refused = "this scene cannot open another top step: it was opened with no tree root to reload from"
            return
        }
        openTop(p)
    }

    func openTop(_ p: [Int], _ change: @escaping @MainActor () throws -> Void = {}) {
        var p = p
        if p.count == 1 {
            p += Scenes.openStepPath(scene.path, top: p[0])
        }
        Scenes.writeOpenStep(scene.path, p)
        reload?(change)
    }

    func addInner(_ p: [Int]) -> [Int] {
        let n = (doc.numbers(p).last ?? 0) + 1
        ViewState.setFlag(scene.path, Builder.keyTreeOpen, StepStore.pathKey(p), true)
        changeSteps { d in
            d.edit(p) { s in
                var c = Package.Step()
                if n == 1 {
                    c.amounts = s.amounts
                    s.amounts = [:]
                    c.file.turns = s.file.turns
                    s.file.turns = []
                }
                s.steps[n] = c
            }
        }
        return p + [n]
    }

    func onlyInner(_ p: [Int]) -> [Int]? {
        let up = Array(p.dropLast()), ns = doc.numbers(up)
        return p.count < base.count + 2 || crosses(p) || ns.count != 1 ? nil : up + ns
    }

    func dropLevel(_ p: [Int]) -> Bool {
        guard let only = onlyInner(p) else {
            return false
        }
        let up = Array(only.dropLast()), n = only[only.count - 1]
        changeSteps { d in
            d.edit(up) { s in
                s.amounts = s.steps[n]?.amounts ?? [:]
                s.file.turns = s.steps[n]?.file.turns ?? []
                s.steps = [:]
            }
        }
        treeGo(up)
        return true
    }
}
