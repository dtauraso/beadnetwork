import SwiftUI

struct StepRow: View {
    let model: Builder.Model
    let step: Int
    let depth: Int
    @Environment(Builder.Player.self) var player
    @State var renaming = false
    @State var draft = ""

    var n: Int { model.r.number(step) }

    func op(_ op: Builder.TreeOp) {
        player.stop()
        model.treeStepOp(op, step)
    }

    func open() {
        player.stop()
        model.treeOpen(step)
    }

    var body: some View {
        let steps = model.steps, kids = model.r[step, Line.steps.count], folds = kids > 0 && !steps.finding
        HStack(spacing: 4) {
            Button {
                player.stop()
                steps.toggleFold(step)
            } label: {
                Image(systemName: steps.isUnfolded(step) ? "chevron.down" : "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Card.label2)
                    .frame(width: 28, height: 40)
                    .contentShape(Rectangle())
                    .opacity(folds ? 1 : 0)
            }
            .buttonStyle(.plain)
            .disabled(!folds)
            Button(action: open) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Circle().fill(Builder.stepColour(n)).frame(width: 9, height: 9)
                        Text(steps.label(step))
                            .font(.system(size: 15, weight: steps.here(step) ? .semibold : .regular))
                            .lineLimit(1)
                            .truncationMode(.tail)
                        if kids > 0 {
                            Text("\(kids)").font(.system(size: 14)).foregroundStyle(Card.label2)
                        }
                        Spacer(minLength: 0)
                    }
                    if steps.finding && model.r.up(step) != Records.root {
                        Text("in " + steps.pathLabel(model.r.up(step))).font(.system(size: 13)).foregroundStyle(Card.label2)
                    }
                    if kids == 0 {
                        pairs
                    }
                }
                .padding(.vertical, 6)
                .frame(minHeight: 40)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if model.moving != 0 {
                if steps.isTop(step) {
                    Button("Move here") { model.moveLink(model.moving, to: step) }
                        .buttonStyle(CardPill(lit: false))
                }
            } else {
                StepPlus(model: model, step: step, n: n)
                menu
            }
        }
        .padding(.leading, 4 + CGFloat(depth) * 22)
        .padding(.trailing, 4)
        .background(steps.isShown(step) ? Card.lit : Color.clear)
        .alert("Rename step \(n)", isPresented: $renaming) {
            TextField("a step name", text: $draft)
            Button("Rename") { steps.name(step, draft) }
            Button("Cancel", role: .cancel) {}
        }
    }

    @ViewBuilder
    var pairs: some View {
        let ts = model.r.all(step, .turns)
        if ts.isEmpty {
            Text("no links in this step").font(.system(size: 13)).foregroundStyle(Card.label2)
        } else {
            ChipGrid(count: ts.count) {
                ForEach(ts, id: \.self) { PairChip(link: model.r.ref(model.r[$0, Line.uses.owner]), colour: Builder.stepColour(n)) }
            }
        }
    }

    var menu: some View {
        Menu {
            Button("Open", action: open)
            Button("Rename") {
                draft = model.r.text(step)
                renaming = true
            }
            Button("Add step after") { op(.add) }
            Button("Add inner step") { op(.inner) }
            Button("Duplicate") { op(.copy) }
            Button("Move earlier") { op(.earlier) }
            Button("Move later") { op(.later) }
            Button("Delete step", role: .destructive) { op(.drop) }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Card.faint)
                .frame(width: Card.touch, height: 40)
                .contentShape(Rectangle())
        }
    }
}
