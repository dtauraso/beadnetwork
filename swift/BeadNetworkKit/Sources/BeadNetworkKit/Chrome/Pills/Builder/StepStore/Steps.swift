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
        @ObservationIgnored weak var stage: SceneEntities?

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
            let old = shown, was = way(old), now = way(s)
            was.forEach { r[$0, Field.Step.here] = 0 }
            r[top, Field.Step.open] = s
            now.forEach { r[$0, Field.Step.here] = 1 }
            r[s, Field.Step.here] = 2
            closed = false
            for p in Set(was).symmetricDifference(now) {
                r.each(p, .held, redraw)
            }
            for p in Set([old, s]) where p != 0 {
                r.each(p, .turns) { redraw(r[$0, Line.uses.owner]) }
            }
        }

        func redraw(_ link: Int) { stage?.turned(r.ref(link).name) }

        func unmark() { way(shown).forEach { r[$0, Field.Step.here] = 0 } }

        private func way(_ s: Int) -> [Int] {
            var at = s, out: [Int] = []
            while at != 0 {
                out.append(at)
                at = at == top ? 0 : r.up(at)
            }
            return out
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

        func label(_ s: Int) -> String {
            let name = r.text(s), n = r.number(s)
            return name.isEmpty ? "step \(n)" : "step \(n) · \(name)"
        }

        var crumbs: String { crumbs(shown) }

        private func crumbs(_ s: Int) -> String {
            let up = r.up(s), own = label(s)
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
