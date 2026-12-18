import SwiftUI

public struct LinksPanel: View {
    @Bindable var model: Builder.Model
    var tree = true

    public init(model: Builder.Model, tree: Bool = true) {
        self.model = model
        self.tree = tree
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                BoardTabs(tabs: [(Builder.linksLabel, Builder.tabLinks), ("Network", Builder.tabNetwork), ("New", Builder.tabNew)], selected: $model.tab)
                Spacer()
                Button("Frame") { model.openFrame(!model.framePop) }
                    .buttonStyle(BoardChip(lit: model.framePop))
                    .padding(.trailing, 8)
                    .popover(isPresented: Binding(get: { model.framePop }, set: { if !$0 { model.openFrame(false) } })) {
                        FramePopover(model: model)
                    }
            }
            .background(Board.card)
            Rectangle().fill(Board.guide).frame(height: 1)
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    if model.tab == Builder.tabNew {
                        NewNodeCard(model: model)
                    } else if model.tab == Builder.tabNetwork {
                        NetworkCard(model: model)
                        ReadoutCard(model: model)
                    } else if let e = empty {
                        Text(e.title).font(.system(size: 15, weight: .semibold))
                        Text(e.sub).font(.system(size: Board.chipPx)).foregroundStyle(Board.mute)
                        Button("Open Network…") { model.tab = Builder.tabNetwork }
                            .buttonStyle(BoardChip(pri: true))
                    } else if tree {
                        StepList(model: model)
                    } else {
                        OpenStep(model: model)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
            }
            if !model.refused.isEmpty {
                toast
            }
        }
        .boardPanel()
    }

    var empty: (title: String, sub: String)? {
        guard model.links.isEmpty else {
            return nil
        }
        if model.nodes.count == 1 {
            return ("Node \(model.nodes[0]) has nothing to turn against.", "A link needs two nodes.")
        }
        return ("No links yet.", "add nodes and links, then come back here to animate them")
    }

    var toast: some View {
        HStack(alignment: .top) {
            Text(model.refused).font(.system(size: Board.chipPx)).foregroundStyle(Board.warn)
            Spacer()
            Button("✕") { model.refused = "" }.foregroundStyle(Board.warn)
        }
        .padding(10)
        .background(Board.warnFill, in: RoundedRectangle(cornerRadius: Board.radius))
        .overlay(RoundedRectangle(cornerRadius: Board.radius).strokeBorder(Board.warn.opacity(0.4)))
        .padding(12)
    }
}
