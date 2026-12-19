import SwiftUI

struct StepList: View {
    @Bindable var model: Builder.Model
    @State var renaming: [Int]?
    @State var draft = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Steps").font(.system(size: Card.title, weight: .bold))
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass").foregroundStyle(Card.label2)
                TextField("find a step…", text: $model.treeFind)
                    .textFieldStyle(.plain)
                    .autocorrectionDisabled()
                    .onChange(of: model.treeFind) { model.readTree() }
            }
            .font(.system(size: 17))
            .padding(.horizontal, 10)
            .frame(height: 36)
            .background(Card.fill, in: RoundedRectangle(cornerRadius: 10))
            HStack(spacing: 8) {
                Text("showing " + model.crumbs)
                    .font(.system(size: 12))
                    .foregroundStyle(Card.label2)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: 0)
                Button(model.folder == nil ? "▶ play" : model.folderLabel) { model.folderPlay() }
                    .buttonStyle(CardPill(lit: model.folder != nil))
            }
            if model.tree.isEmpty && model.treeFind.isEmpty {
                Text("one step — its links are in the open step").font(.system(size: 14)).foregroundStyle(Card.label2)
            } else if model.tree.isEmpty {
                Text("no step name contains \"\(model.treeFind)\"").font(.system(size: 14)).foregroundStyle(Card.label2)
            }
            if !model.tree.isEmpty {
                CardGroup {
                    ForEach(model.tree, id: \.self) { r in
                        row(r)
                    }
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
        HStack(spacing: 4) {
            Button {
                model.toggleTreeFold(r.path)
            } label: {
                Image(systemName: r.open ? "chevron.down" : "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Card.label2)
                    .frame(width: 28, height: 40)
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
                        .font(.system(size: 15, weight: r.here ? .semibold : .regular))
                        .lineLimit(1)
                        .truncationMode(.tail)
                    if r.kids > 0 {
                        Text("\(r.kids)").font(.system(size: 14)).foregroundStyle(Card.label2)
                    }
                    Spacer(minLength: 0)
                }
                .frame(minHeight: 40)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            order(r)
            menu(r)
        }
        .padding(.leading, 4 + CGFloat(r.depth) * 22)
        .padding(.trailing, 4)
        .background(r.shown ? Card.lit : Color.clear)
    }

    func order(_ r: StepStore.StepRow) -> some View {
        Menu {
            ForEach(StepStore.graphs(model.doc, r.path), id: \.path) { g in
                Section(g.label) {
                    ForEach(g.chains, id: \.self) { c in
                        ForEach(StepStore.lines(c), id: \.self) { line in
                            Button(line) { model.treeOpen(g.path) }
                        }
                        Divider()
                    }
                    ForEach(g.free, id: \.self) { n in
                        Button("node \(n)") { model.treeOpen(g.path) }
                    }
                    if g.chains.isEmpty && g.free.isEmpty {
                        Text("no links")
                    }
                }
            }
        } label: {
            Image(systemName: "list.number")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Card.label2)
                .frame(width: Card.touch, height: 40)
                .contentShape(Rectangle())
        }
    }

    func menu(_ r: StepStore.StepRow) -> some View {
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
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Card.faint)
                .frame(width: Card.touch, height: 40)
                .contentShape(Rectangle())
        }
    }
}
