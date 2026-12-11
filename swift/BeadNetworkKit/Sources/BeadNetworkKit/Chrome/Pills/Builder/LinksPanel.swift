import SwiftUI

public struct LinksPanel: View {
    @Bindable var model: Builder.Model

    public init(model: Builder.Model) {
        self.model = model
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Picker("", selection: $model.tab) {
                    Text(Builder.linksLabel).tag(Builder.tabLinks)
                    Text("Network").tag(Builder.tabNetwork)
                    Text("New").tag(Builder.tabNew)
                }
                .pickerStyle(.segmented)
                .frame(width: 260)
                Spacer()
                Button("Frame") { model.openFrame(!model.framePop) }
                    .popover(isPresented: Binding(get: { model.framePop }, set: { if !$0 { model.openFrame(false) } })) {
                        FramePopover(model: model)
                    }
            }
            .padding(12)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    if model.tab == Builder.tabNew {
                        NewNodeCard(model: model)
                    } else if model.tab == Builder.tabNetwork {
                        NetworkCard(model: model)
                        ReadoutCard(model: model)
                    } else if let e = empty {
                        Text(e.title).font(.body.weight(.semibold))
                        Text(e.sub).font(.callout).foregroundStyle(.secondary)
                        Button("Open Network…") { model.tab = Builder.tabNetwork }
                            .buttonStyle(.bordered)
                    } else {
                        StepList(model: model)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
            }
            if !model.refused.isEmpty {
                toast
            }
        }
        .background(.regularMaterial)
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
            Text(model.refused).font(.callout)
            Spacer()
            Button("✕") { model.refused = "" }
        }
        .padding(10)
        .background(Color.orange.opacity(0.2), in: RoundedRectangle(cornerRadius: 8))
        .padding(12)
    }
}
