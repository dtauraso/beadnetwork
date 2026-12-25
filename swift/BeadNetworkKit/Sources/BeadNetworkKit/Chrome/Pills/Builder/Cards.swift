import Observation

extension Builder {
    @MainActor
    @Observable
    final class Cards {
        let model: Model
        var open: Set<String> {
            get { model.openLinks }
            set { model.openLinks = newValue }
        }
        var panelShown = false
        var framePop = false
        var frameDraft: [String: Double] = [:]
        var tab = Builder.tabLinks
        var netPick = Builder.netNodes
        var netItem: [String: String] = [:]
        var newNode = Builder.NewNode()
        var tail: String?

        init(_ model: Model) {
            self.model = model
        }

        func flip(_ name: String) {
            if open.remove(name) == nil {
                open.insert(name)
            }
        }

        func openFrame(_ on: Bool) {
            framePop = on
            frameDraft = [:]
        }

        func applyFrame() {
            let edits = frameDraft
            openFrame(false)
            model.applyFrame(edits)
        }
    }
}
