import SwiftUI

struct StepList: View {
    @Bindable var model: Builder.Model
    var inline = true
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
                .textFieldStyle(.plain)
                .font(.system(size: Board.chipPx))
                .padding(.horizontal, 6)
                .frame(minHeight: Board.rowH)
                .boardBox()
                .autocorrectionDisabled()
                .onChange(of: model.treeFind) { model.readTree() }
            HStack {
                Text("showing " + model.crumbs).font(.system(size: Board.smallPx)).foregroundStyle(Board.mute)
                Spacer()
                Button(model.folderLabel) { model.folderPlay() }
                    .buttonStyle(BoardChip(lit: model.folder != nil))
            }
            if model.tree.isEmpty && model.treeFind.isEmpty && inline {
                LinkRows(model: model)
            } else if model.tree.isEmpty && model.treeFind.isEmpty {
                Text("one step — its links are in the open step").font(.system(size: Board.chipPx)).foregroundStyle(Board.mute)
            } else if model.tree.isEmpty {
                Text("no step name contains \"\(model.treeFind)\"").font(.system(size: Board.chipPx)).foregroundStyle(Board.mute)
            }
            ForEach(items, id: \.self) { item in
                switch item {
                case .row(let r):
                    row(r)
                    if inline && r.shown && !model.steps.closed {
                        VStack(alignment: .leading, spacing: 8) {
                            StepHead(model: model, step: model.stepShown)
                            LinkRows(model: model)
                        }
                        .padding(.leading, CGFloat(r.depth) * 16 + 8)
                    }
                case .add(let depth, let after):
                    Button("＋ add step") { model.treeStepOp(.add, after) }
                        .font(.system(size: Board.chipPx))
                        .foregroundStyle(Board.mute)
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


    func row(_ r: StepStore.StepRow) -> some View {
        HStack(spacing: 6) {
            Button {
                model.toggleTreeFold(r.path)
            } label: {
                Image(systemName: r.open ? "chevron.down" : "chevron.right")
                    .font(.system(size: Board.smallPx, weight: .semibold))
                    .foregroundStyle(Board.mute)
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
                        .font(.system(size: Board.px, weight: r.here ? .bold : .regular))
                        .foregroundStyle(r.here ? Board.ink : Board.mute)
                    if r.kids > 0 {
                        Text("\(r.kids)").font(.system(size: Board.smallPx)).foregroundStyle(Board.mute)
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
                Image(systemName: "ellipsis")
                    .font(.system(size: Board.chipPx, weight: .semibold))
                    .foregroundStyle(Board.mute)
                    .frame(width: 32, height: 28)
            }
        }
        .padding(.vertical, 4)
        .padding(.leading, CGFloat(r.depth) * 16 + 4)
        .padding(.trailing, 8)
        .background(r.shown ? Board.on : Color.clear, in: RoundedRectangle(cornerRadius: Board.radius))
    }
}
