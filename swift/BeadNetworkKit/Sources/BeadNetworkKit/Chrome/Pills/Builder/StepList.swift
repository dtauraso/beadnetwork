import SwiftUI

struct StepList: View {
    let model: Builder.Model
    @State var renaming: Int?
    @State var draft = ""

    var body: some View {
        let shown = model.stepShown
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("showing step \(shown)").font(.caption).foregroundStyle(.secondary)
                Spacer()
                if let last = model.steps.disk.numbers.last {
                    Button("＋ step") { model.stepDirOp(.add, last) }
                        .font(.callout)
                }
            }
            ForEach(model.steps.disk.numbers, id: \.self) { n in
                header(n, shown: n == shown)
                if n == shown && !model.steps.closed {
                    LinkRows(model: model)
                        .padding(.leading, 8)
                }
            }
        }
        .alert("Rename step \(renaming ?? 0)", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
            TextField("a step name", text: $draft)
            Button("Rename") {
                if let n = renaming {
                    model.nameStep(n, draft)
                }
                renaming = nil
            }
            Button("Cancel", role: .cancel) { renaming = nil }
        }
    }

    func header(_ n: Int, shown: Bool) -> some View {
        HStack {
            Button {
                model.showStep(n)
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: shown && !model.steps.closed ? "chevron.down" : "chevron.right")
                        .font(.caption)
                    Text("step " + model.steps.disk.stepLabel(n))
                        .font(.body.weight(shown ? .semibold : .regular))
                }
            }
            .buttonStyle(.plain)
            Spacer()
            Menu {
                Button("Move earlier") { model.stepDirOp(.earlier, n) }
                Button("Move later") { model.stepDirOp(.later, n) }
                Button("Rename") {
                    draft = model.steps.disk.names[n] ?? ""
                    renaming = n
                }
                Button("Add step after") { model.stepDirOp(.add, n) }
                Button("Duplicate") { model.stepDirOp(.copy, n) }
                Button("Delete step", role: .destructive) { model.stepDirOp(.drop, n) }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 8)
        .background(shown ? DialView.accent.opacity(0.12) : Color.clear, in: RoundedRectangle(cornerRadius: 6))
    }
}
