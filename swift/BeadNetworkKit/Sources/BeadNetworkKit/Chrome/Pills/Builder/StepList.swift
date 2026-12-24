import SwiftUI

struct StepList: View {
    let model: Builder.Model
    @Environment(Builder.Player.self) var player
    @State var renaming: [Int]?
    @State var draft = ""
    @State var wide: CGFloat = 300

    var body: some View {
        @Bindable var steps = model.steps
        VStack(alignment: .leading, spacing: 10) {
            Text("Steps").font(.system(size: Card.title, weight: .bold))
            let paint = NetGraph.shows(model) ? model.stepPaint() : [:]
            if NetGraph.shows(model), !paint.isEmpty {
                CardGroup {
                    let g = NetGraph(model: model, paint: paint, names: Set(paint.keys))
                    g.frame(height: min(150, NetGraph.height(g.pts, wide - 12))).padding(6)
                }
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { wide = $0 }
            }
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass").foregroundStyle(Card.label2)
                TextField("find a step…", text: $steps.treeFind)
                    .textFieldStyle(.plain)
                    .autocorrectionDisabled()
                    .onChange(of: steps.treeFind) { steps.readTree() }
            }
            .font(.system(size: 17))
            .padding(.horizontal, 10)
            .frame(height: 36)
            .background(Card.fill, in: RoundedRectangle(cornerRadius: 10))
            HStack(spacing: 8) {
                Text("showing " + steps.crumbs)
                    .font(.system(size: 12))
                    .foregroundStyle(Card.label2)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: 0)
                Button(player.folderLabel) { player.folderPlay() }
                    .buttonStyle(CardPill(lit: player.folder != nil))
            }
            if steps.tree.isEmpty && steps.treeFind.isEmpty {
                HStack(spacing: 4) {
                    Text("one step — its links are in the open step").font(.system(size: 14)).foregroundStyle(Card.label2)
                    Spacer(minLength: 0)
                    StepPlus(model: model, path: [1])
                }
            } else if steps.tree.isEmpty {
                Text("no step name contains \"\(steps.treeFind)\"").font(.system(size: 14)).foregroundStyle(Card.label2)
            }
            if !steps.tree.isEmpty {
                CardGroup {
                    ForEach(steps.tree, id: \.self) { r in
                        row(r)
                    }
                }
            }
        }
        .alert("Rename step \(StepStore.pathKey(renaming ?? []))", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
            TextField("a step name", text: $draft)
            Button("Rename") {
                if let p = renaming {
                    steps.namePath(p, draft)
                }
                renaming = nil
            }
            Button("Cancel", role: .cancel) { renaming = nil }
        }
    }

    func open(_ p: [Int]) {
        player.stop()
        model.steps.treeOpen(p)
    }

    func op(_ op: Builder.TreeOp, _ p: [Int]) {
        player.stop()
        model.treeStepOp(op, p)
    }

    func row(_ r: StepStore.StepRow) -> some View {
        HStack(spacing: 4) {
            Button {
                player.stop()
                model.steps.toggleTreeFold(r.path)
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
                open(r.path)
            } label: {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Circle().fill(Builder.stepColour(r.path.last ?? 1)).frame(width: 9, height: 9)
                        Text(r.label)
                            .font(.system(size: 15, weight: r.here ? .semibold : .regular))
                            .lineLimit(1)
                            .truncationMode(.tail)
                        if r.kids > 0 {
                            Text("\(r.kids)").font(.system(size: 14)).foregroundStyle(Card.label2)
                        }
                        Spacer(minLength: 0)
                    }
                    if r.kids == 0 {
                        pairs(r.path)
                    }
                }
                .padding(.vertical, 6)
                .frame(minHeight: 40)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            StepPlus(model: model, path: r.path)
            menu(r)
        }
        .padding(.leading, 4 + CGFloat(r.depth) * 22)
        .padding(.trailing, 4)
        .background(r.shown ? Card.lit : Color.clear)
    }

    @ViewBuilder
    func pairs(_ path: [Int]) -> some View {
        let n = path.last ?? 1
        let ps = model.linksIn(path)
        if ps.isEmpty {
            Text("no links in this step").font(.system(size: 13)).foregroundStyle(Card.label2)
        } else {
            ChipGrid(count: ps.count) {
                ForEach(ps, id: \.name) { PairChip(link: $0, colour: Builder.stepColour(n)) }
            }
        }
    }

    func menu(_ r: StepStore.StepRow) -> some View {
        Menu {
            Button("Open") { open(r.path) }
            Button("Rename") {
                draft = model.steps.pathName(r.path)
                renaming = r.path
            }
            Button("Add step after") { op(.add, r.path) }
            Button("Add inner step") { op(.inner, r.path) }
            Button("Duplicate") { op(.copy, r.path) }
            Button("Move earlier") { op(.earlier, r.path) }
            Button("Move later") { op(.later, r.path) }
            Button("Delete step", role: .destructive) { op(.drop, r.path) }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Card.faint)
                .frame(width: Card.touch, height: 40)
                .contentShape(Rectangle())
        }
    }
}
