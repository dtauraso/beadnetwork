import Foundation
import Observation

extension Builder {
    @MainActor
    @Observable
    final class Steps {
        let scene: Startup.Scene
        let doc: StepNode
        var holders: [String: [Int]] = [:]
        var level: [Int] = []
        let openTop: Int
        var shown = 0
        var closed = false
        var open: [String: Bool]
        var naming: [Package.LinkRef: [StepNode]] = [:]
        var shape = 0
        var tree: [StepStore.StepRow] = []
        var treeFind = ""
        var refused = ""
        var reload: Startup.Reload?

        init(_ scene: Startup.Scene) {
            self.scene = scene
            doc = StepNode(scene.steps.root)
            openTop = scene.top
            open = ViewState.flags(scene.path, Builder.keyStepOpen)
            if let s = doc.step(base) {
                indexAll(s)
            }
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
            readTree()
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
    }
}
