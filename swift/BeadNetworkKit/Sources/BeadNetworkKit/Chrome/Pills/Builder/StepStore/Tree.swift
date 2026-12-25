import Foundation

extension Builder.Steps {
    func finds(_ s: Int) -> Bool { found?.contains(s) ?? true }

    func isUnfolded(_ s: Int) -> Bool {
        if r.isLeaf(s) {
            return false
        }
        let fold = r[s, Field.Step.fold]
        return found != nil || fold == 1 || fold == 0 && here(s) && !isShown(s)
    }

    func setFold(_ s: Int, _ on: Bool) { r[s, Field.Step.fold] = on ? 1 : 2 }

    func toggleFold(_ s: Int) { setFold(s, !isUnfolded(s)) }

    func find() {
        let text = treeFind.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if text.isEmpty {
            found = nil
            return
        }
        var now: Set<Int> = []
        for s in r.all(Records.root, .steps) {
            _ = find(text, s, &now)
        }
        found = now
    }

    private func find(_ text: String, _ s: Int, _ into: inout Set<Int>) -> Bool {
        var has = label(s).lowercased().contains(text)
        for c in r.all(s, .steps) where find(text, c, &into) {
            has = true
        }
        if has {
            into.insert(s)
        }
        return has
    }

    func leaf(in s: Int) -> Int {
        var at = s
        while !r.isLeaf(at) {
            at = r[at, Line.steps.first]
        }
        return at
    }

    func leaf(after s: Int, under up: Int) -> Int {
        var at = s
        while at != up && r[at, Line.steps.after] == 0 {
            at = r.up(at)
        }
        return at == up ? 0 : leaf(in: r[at, Line.steps.after])
    }
}
