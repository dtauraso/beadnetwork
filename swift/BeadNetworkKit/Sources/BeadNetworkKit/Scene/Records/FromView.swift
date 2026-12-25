import Foundation

extension Records {
    func takeView(_ scene: URL) {
        let root = Self.root, whole = self[root, Line.nodes.first] != 0
        for (key, on) in ViewState.flags(scene, "treeOpen") {
            let s = step(key, under: root)
            if s != root {
                self[s, Field.Step.fold] = on ? 1 : 2
            }
        }
        if !whole {
            for (i, t) in all(root, .steps).enumerated() {
                let s = step(ViewState.string(scene, "openStep.\(i + 1)") ?? "", under: t)
                self[t, Field.Step.open] = s == t ? 0 : s
            }
        }
        let s = step(ViewState.string(scene, "openStep") ?? "", under: root)
        if s == root {
            return
        }
        let t = whole ? root : top(s)
        self[root, Field.Step.open] = whole ? s : t
        if s != t {
            self[t, Field.Step.open] = s
        }
    }

    private func step(_ key: String, under: Int) -> Int {
        var at = under
        for part in key.split(separator: "/") {
            guard let n = Int(part), n > 0, n <= self[at, Line.steps.count] else {
                return under
            }
            at = all(at, .steps)[n - 1]
        }
        return at
    }
}
