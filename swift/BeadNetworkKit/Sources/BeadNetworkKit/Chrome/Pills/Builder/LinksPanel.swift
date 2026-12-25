import SwiftUI

struct LinksPanel: View {
    let model: Builder.Model
    @Environment(Builder.Cards.self) var cards

    var body: some View {
        @Bindable var cards = cards
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text("Open step").font(.system(size: Card.title, weight: .bold))
                Spacer()
                Button("Frame") { cards.openFrame(!cards.framePop) }
                    .buttonStyle(CardPill(lit: cards.framePop))
                    .popover(isPresented: Binding(get: { cards.framePop }, set: { if !$0 { cards.openFrame(false) } })) {
                        FramePopover(model: model)
                    }
            }
            Picker("", selection: $cards.tab) {
                Text(Builder.linksLabel).tag(Builder.tabLinks)
                Text("Network").tag(Builder.tabNetwork)
                Text("New").tag(Builder.tabNew)
            }
            .pickerStyle(.segmented)
            .controlSize(.large)
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    if cards.tab == Builder.tabNetwork && model.nodeCount > 0 {
                        NetworkHead(model: model).padding(.bottom, 4)
                    }
                    if cards.tab == Builder.tabLinks && empty == nil {
                        LinksHead(model: model).padding(.bottom, 4)
                    }
                    if cards.tab == Builder.tabNew {
                        NewNodeCard(model: model)
                    } else if cards.tab == Builder.tabNetwork {
                        NetworkCard(model: model)
                    } else if let e = empty {
                        Text(e.title).font(.system(size: 17, weight: .semibold))
                        Text(e.sub).font(.system(size: 14)).foregroundStyle(Card.label2)
                        Button("Open New…") { cards.tab = Builder.tabNew }
                            .buttonStyle(CardPill())
                    } else {
                        LinkFold(model: model)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if !model.steps.refused.isEmpty {
                toast
            }
        }
        .padding(16)
        .cardSurface()
        .onAppear { cards.panelShown = true }
        .onDisappear { cards.panelShown = false }
    }

    var empty: (title: String, sub: String)? {
        guard model.firstLink == 0 else {
            return nil
        }
        if model.nodeCount == 1, let only = model.firstNode {
            return ("Node \(only) has nothing to turn against.", "A link needs two nodes.")
        }
        return ("No links yet.", "add nodes in New, link them with step 1's + in the Steps card, then come back here to animate them")
    }

    var toast: some View {
        HStack(alignment: .top) {
            Text(model.steps.refused).font(.system(size: 14)).foregroundStyle(Board.warn)
            Spacer()
            Button("✕") { model.steps.refused = "" }.foregroundStyle(Board.warn)
        }
        .padding(10)
        .background(Board.warnFill, in: RoundedRectangle(cornerRadius: Board.radius))
        .overlay(RoundedRectangle(cornerRadius: Board.radius).strokeBorder(Board.warn.opacity(0.4)))
    }
}
