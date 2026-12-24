import SwiftUI

public struct LinksPanel: View {
    @Bindable var model: Builder.Model
    public init(model: Builder.Model) {
        self.model = model
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text("Open step").font(.system(size: Card.title, weight: .bold))
                Spacer()
                Button("Frame") { model.openFrame(!model.framePop) }
                    .buttonStyle(CardPill(lit: model.framePop))
                    .popover(isPresented: Binding(get: { model.framePop }, set: { if !$0 { model.openFrame(false) } })) {
                        FramePopover(model: model)
                    }
            }
            Picker("", selection: $model.tab) {
                Text(Builder.linksLabel).tag(Builder.tabLinks)
                Text("Network").tag(Builder.tabNetwork)
                Text("New").tag(Builder.tabNew)
            }
            .pickerStyle(.segmented)
            .controlSize(.large)
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    if model.tab == Builder.tabNetwork && !model.nodes.isEmpty {
                        NetworkHead(model: model).padding(.bottom, 4)
                    }
                    if model.tab == Builder.tabLinks && empty == nil {
                        LinksHead(model: model).padding(.bottom, 4)
                    }
                    if model.tab == Builder.tabNew {
                        NewNodeCard(model: model)
                    } else if model.tab == Builder.tabNetwork {
                        NetworkCard(model: model)
                    } else if let e = empty {
                        Text(e.title).font(.system(size: 17, weight: .semibold))
                        Text(e.sub).font(.system(size: 14)).foregroundStyle(Card.label2)
                        Button("Open New…") { model.tab = Builder.tabNew }
                            .buttonStyle(CardPill())
                    } else {
                        LinkFold(model: model)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if !model.refused.isEmpty {
                toast
            }
        }
        .padding(16)
        .cardSurface()
        .onAppear { model.panelShown = true }
        .onDisappear { model.panelShown = false }
    }

    var empty: (title: String, sub: String)? {
        guard model.links.isEmpty else {
            return nil
        }
        if model.nodes.count == 1 {
            return ("Node \(model.nodes[0]) has nothing to turn against.", "A link needs two nodes.")
        }
        return ("No links yet.", "add nodes in New, link them with step 1's + in the Steps card, then come back here to animate them")
    }

    var toast: some View {
        HStack(alignment: .top) {
            Text(model.refused).font(.system(size: 14)).foregroundStyle(Board.warn)
            Spacer()
            Button("✕") { model.refused = "" }.foregroundStyle(Board.warn)
        }
        .padding(10)
        .background(Board.warnFill, in: RoundedRectangle(cornerRadius: Board.radius))
        .overlay(RoundedRectangle(cornerRadius: Board.radius).strokeBorder(Board.warn.opacity(0.4)))
    }
}
