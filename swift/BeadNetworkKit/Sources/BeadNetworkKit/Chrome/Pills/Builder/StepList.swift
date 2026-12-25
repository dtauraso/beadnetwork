import SwiftUI

struct StepList: View {
    let model: Builder.Model
    @Environment(Builder.Player.self) var player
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
                    .onChange(of: steps.treeFind) { steps.find() }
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
            if steps.found?.isEmpty == true {
                Text("no step name contains \"\(steps.treeFind)\"").font(.system(size: 14)).foregroundStyle(Card.label2)
            } else {
                CardGroup {
                    StepBranches(model: model, under: Records.root, depth: 0)
                }
            }
        }
    }
}
