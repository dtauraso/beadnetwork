import SwiftUI

struct StepList: View {
    @Bindable var model: Builder.Model
    @State var renaming: [Int]?
    @State var draft = ""

    enum Item: Hashable {
        case row(StepStore.StepRow)
        case add(depth: Int, after: [Int])
    }

    var items: [Item] {
        var out: [Item] = []
        var last: [Int: [Int]] = [:]
        let finding = !model.treeFind.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        for (i, r) in model.tree.enumerated() {
            last[r.depth] = r.path
            let next = i + 1 < model.tree.count ? model.tree[i + 1].depth : -1
            out.append(.row(r))
            var d = r.depth
            while d > next && !finding {
                out.append(.add(depth: d, after: last[d] ?? []))
                d -= 1
            }
        }
        return out
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            TextField("find a step…", text: $model.treeFind)
                .textFieldStyle(.roundedBorder)
                .autocorrectionDisabled()
                .onChange(of: model.treeFind) { model.readTree() }
            HStack {
                Text("showing " + crumbs).font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button(model.folderLabel) { model.folderPlay() }
                    .font(.callout.weight(model.folder != nil ? .semibold : .regular))
                    .buttonStyle(.bordered)
            }
            if model.tree.isEmpty && model.treeFind.isEmpty {
                LinkRows(model: model)
            } else if model.tree.isEmpty {
                Text("no step name contains \"\(model.treeFind)\"").font(.callout).foregroundStyle(.secondary)
            }
            ForEach(items, id: \.self) { item in
                switch item {
                case .row(let r):
                    row(r)
                    if r.shown && !model.steps.closed {
                        VStack(alignment: .leading, spacing: 8) {
                            StepHead(model: model, step: model.stepShown)
                            LinkRows(model: model)
                        }
                        .padding(.leading, CGFloat(r.depth) * 16 + 8)
                    }
                case .add(let depth, let after):
                    Button("＋ step") { model.treeStepOp(.add, after) }
                        .font(.callout)
                        .padding(.leading, CGFloat(depth) * 16 + 22)
                }
            }
        }
        .alert("Rename step \(StepStore.pathKey(renaming ?? []))", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
            TextField("a step name", text: $draft)
            Button("Rename") {
                if let p = renaming {
                    model.namePath(p, draft)
                }
                renaming = nil
            }
            Button("Cancel", role: .cancel) { renaming = nil }
        }
    }

    var crumbs: String {
        let p = model.openPath
        return p.indices.map { i in
            StepStore.labelAt(StepStore.pathDir(model.scene.path, Array(p.prefix(i))), p[i])
        }.joined(separator: " / ")
    }

    func row(_ r: StepStore.StepRow) -> some View {
        HStack(spacing: 6) {
            Button {
                model.toggleTreeFold(r.path)
            } label: {
                Image(systemName: r.open ? "chevron.down" : "chevron.right")
                    .font(.callout.weight(.semibold))
                    .frame(width: 32, height: 32)
                    .contentShape(Rectangle())
                    .opacity(r.kids > 0 ? 1 : 0)
            }
            .buttonStyle(.plain)
            .disabled(r.kids == 0)
            Button {
                model.treeOpen(r.path)
            } label: {
                HStack(spacing: 6) {
                    Text(r.label)
                        .font(.body.weight(r.here ? .semibold : .regular))
                    if r.kids > 0 {
                        Text("\(r.kids)").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            .buttonStyle(.plain)
            Spacer()
            Menu {
                Button("Open") { model.treeOpen(r.path) }
                Button("Rename") {
                    draft = model.pathName(r.path)
                    renaming = r.path
                }
                Button("Add step after") { model.treeStepOp(.add, r.path) }
                Button("Add inner step") { model.treeStepOp(.inner, r.path) }
                Button("Duplicate") { model.treeStepOp(.copy, r.path) }
                Button("Move earlier") { model.treeStepOp(.earlier, r.path) }
                Button("Move later") { model.treeStepOp(.later, r.path) }
                Button("Delete step", role: .destructive) { model.treeStepOp(.drop, r.path) }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
        }
        .padding(.vertical, 4)
        .padding(.leading, CGFloat(r.depth) * 16 + 4)
        .padding(.trailing, 8)
        .background(r.shown ? DialView.accent.opacity(0.12) : Color.clear, in: RoundedRectangle(cornerRadius: 6))
    }
}
