import SwiftUI

extension Builder.Model {
    var crumbs: String {
        let p = openPath
        return p.indices.map { i in
            StepStore.label(doc.step(Array(p.prefix(i + 1))), p[i])
        }.joined(separator: " / ")
    }
}

struct OpenStep: View {
    @Bindable var model: Builder.Model

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(model.crumbs.isEmpty ? "step" : model.crumbs)
                .font(.system(size: 15, weight: .semibold))
            if model.steps.closed {
                Text("no step is open — tap one in the step tree")
                    .font(.system(size: Board.chipPx))
                    .foregroundStyle(Board.mute)
            } else {
                StepHead(model: model, step: model.stepShown)
                LinkRows(model: model)
            }
        }
    }
}
