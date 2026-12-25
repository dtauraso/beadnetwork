import Foundation
import Observation

extension Builder {
    @MainActor
    @Observable
    final class Steps {
        @ObservationIgnored let r: Records
        let top: Int
        var closed = false
        var shape = 0
        var treeFind = ""
        var found: Set<Int>?
        var refused = ""
        @ObservationIgnored var reload: Startup.Reload?

        init(_ scene: Startup.Scene) {
            r = scene.records
            top = scene.top
            if r.isLeaf(top) {
                _ = r.addInner(top)
            }
            let s = r[top, Field.Step.open]
            open(s != 0 && s != top && r.kind(s) == .step && r.top(s) == top ? s : r[top, Line.steps.first])
        }

        var shown: Int { r[top, Field.Step.open] }

        var shownOrNil: Int? { closed ? nil : shown }

        var level: Int { r.up(shown) }

        func open(_ s: Int) {
            mark(shown, 0)
            r[top, Field.Step.open] = s
            mark(s, 1)
            r[s, Field.Step.here] = 2
            closed = false
        }

        func unmark() { mark(shown, 0) }

        private func mark(_ s: Int, _ v: Int) {
            var at = s
            while at != 0 {
                r[at, Field.Step.here] = v
                at = at == top ? 0 : r.up(at)
            }
        }

        func here(_ s: Int) -> Bool { r[s, Field.Step.here] != 0 }

        func isShown(_ s: Int) -> Bool { r[s, Field.Step.here] == 2 }

        func crosses(_ s: Int) -> Bool { r.top(s) != top }

        func isTop(_ s: Int) -> Bool { top != Records.root && r.up(s) == Records.root }

        func next(_ s: Int) -> Int {
            var at = r[s, Line.steps.after]
            while at != 0 && !r.isLeaf(at) {
                at = r[at, Line.steps.after]
            }
            return at
        }

        func path(_ s: Int) -> [Int] { s == 0 || s == Records.root ? [] : path(r.up(s)) + [r.number(s)] }

        func pathLabel(_ s: Int) -> String {
            s == Records.root ? "the scene" : "step " + path(s).map(String.init).joined(separator: "/")
        }

        func label(_ s: Int, _ n: Int) -> String {
            let name = r.text(s)
            return name.isEmpty ? "step \(n)" : "step \(n) · \(name)"
        }

        var crumbs: String { crumbs(shown) }

        private func crumbs(_ s: Int) -> String {
            let up = r.up(s), own = label(s, r.number(s))
            return up == 0 || up == Records.root ? own : crumbs(up) + " / " + own
        }

        func name(_ s: Int, _ name: String) {
            let t = name.trimmingCharacters(in: .whitespacesAndNewlines)
            if !r.setText(s, t == "step \(r.number(s))" ? "" : t) {
                refused = "that name is too long: a step's name holds \(Records.textMax) bytes"
            }
        }
    }
}
