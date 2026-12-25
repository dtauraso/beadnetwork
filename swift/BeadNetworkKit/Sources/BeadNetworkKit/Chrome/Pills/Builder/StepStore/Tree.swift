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
        for (i, s) in r.all(Records.root, .steps).enumerated() {
            _ = find(text, s, i + 1, &now)
        }
        found = now
    }

    private func find(_ text: String, _ s: Int, _ n: Int, _ into: inout Set<Int>) -> Bool {
        var has = label(s, n).lowercased().contains(text)
        for (i, c) in r.all(s, .steps).enumerated() where find(text, c, i + 1, &into) {
            has = true
        }
        if has {
            into.insert(s)
        }
        return has
    }

    func leaves(_ s: Int) -> [Int] {
        r.isLeaf(s) ? [s] : r.all(s, .steps).flatMap(leaves)
    }
}
