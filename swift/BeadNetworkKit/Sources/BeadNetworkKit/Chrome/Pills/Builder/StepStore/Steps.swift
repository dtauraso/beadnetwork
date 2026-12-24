import Foundation
import Observation

extension Builder {
    @MainActor
    @Observable
    final class Steps {
        let scene: Startup.Scene
        var doc: Package.Doc
        var holders: [String: [Int]] = [:]
        var level: [Int] = []
        let openTop: Int
        var shown = 0
        var closed = false
        var open: [String: Bool]
        var amts: [String: [StepStore.Edge: Builder.Amount]] = [:]
        var leaves: [[Int]] = []
        var tree: [StepStore.StepRow] = []
        var treeFind = ""
        var refused = ""
        var reload: Startup.Reload?

        init(_ scene: Startup.Scene) {
            self.scene = scene
            doc = scene.steps
            openTop = scene.top
            open = ViewState.flags(scene.path, Builder.keyStepOpen)
            for h in scene.links {
                holders[h.link.name] = h.at
            }
            var p = Scenes.openStepPath(scene.path)
            if openTop > 0 {
                if p.count > 1 && p[0] == openTop {
                    p.removeFirst()
                } else {
                    p = Scenes.openStepPath(scene.path, top: openTop)
                }
            }
            if let last = p.last, doc.step(base + p) != nil {
                level = Array(p.dropLast())
                shown = last
            }
            rereadSteps()
        }

        var base: [Int] { openTop > 0 ? [openTop] : [] }

        func key(_ step: Int) -> String { StepStore.pathKey(base + level + [step]) }

        func write(_ change: () throws -> Void) {
            do {
                try change()
            } catch {
                Package.log.fault("\(self.scene.path.path, privacy: .public): \(String(describing: error), privacy: .public)")
                refused = "not saved: \(error)"
            }
        }

        func changeSteps(_ change: (inout Package.Doc) -> Void) {
            let was = doc
            change(&doc)
            write { try Package.save(scene.path, was.root, doc.root) }
        }

        func rereadSteps() {
            readAmounts()
            readTree()
        }
    }
}
