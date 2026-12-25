import Foundation

extension Builder.Steps {
    var sought: [UInt8] { Records.folded(treeFind.trimmingCharacters(in: .whitespacesAndNewlines)) }

    var finding: Bool { !sought.isEmpty }

    func isUnfolded(_ s: Int) -> Bool {
        if r.isLeaf(s) {
            return false
        }
        let fold = r[s, Field.Step.fold]
        return fold == 1 || fold == 0 && here(s) && !isShown(s)
    }

    func setFold(_ s: Int, _ on: Bool) { r[s, Field.Step.fold] = on ? 1 : 2 }

    func toggleFold(_ s: Int) { setFold(s, !isUnfolded(s)) }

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
