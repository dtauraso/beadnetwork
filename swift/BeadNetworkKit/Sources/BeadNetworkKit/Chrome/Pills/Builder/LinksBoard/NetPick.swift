import SwiftUI

extension Builder {
    public static let netNodes = "nodes"
    public static let netLinks = "links"
    public static let netMove = "move"
    public static let netNumbers = "numbers"
    static let netSections = [netNodes, netLinks, netMove, netNumbers]

    static func netSub(_ sec: String) -> String {
        switch sec {
        case netNodes: "each node's reference Δφ and Δθ, which turn every link out of it"
        case netLinks: "each node, then the nodes it feeds · tap one to unlink"
        case netMove: "to any step; it runs while that step or one inside it is open"
        default: "each node's polar and ref, and each pair"
        }
    }
}

extension Builder.Model {
    func netList(_ sec: String) -> [String] {
        switch sec {
        case Builder.netNodes, Builder.netLinks: nodes
        case Builder.netMove: links.map(\.name)
        default: ["nodes", "pairs"]
        }
    }

    func netChosen(_ sec: String) -> String? {
        let list = netList(sec)
        if let p = netItem[sec], list.contains(p) {
            return p
        }
        return list.first
    }

    var netLit: (nodes: Set<String>, links: Set<String>) {
        guard let p = netChosen(netPick) else {
            return ([], [])
        }
        switch netPick {
        case Builder.netNodes: return ([p], [])
        case Builder.netLinks: return ([p], Set(links.filter { $0.from == p }.map(\.name)))
        case Builder.netMove:
            let l = links.first { $0.name == p }
            return (Set([l?.from, l?.to].compactMap { $0 }), [p])
        default: return ([], [])
        }
    }
}

struct NetworkHead: View {
    @Bindable var model: Builder.Model
    @State var wide: CGFloat = 360

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            CardGroup {
                let g = NetGraph(model: model, lit: model.netLit)
                g.frame(height: NetGraph.height(g.pts, wide - 12)).padding(6)
            }
            Picker("", selection: $model.netPick) {
                ForEach(Builder.netSections, id: \.self) { Text($0).tag($0) }
            }
            .pickerStyle(.segmented)
            let list = model.netList(model.netPick)
            if let pick = model.netChosen(model.netPick) {
                ItemPicker(items: list, pick: pick) { model.netItem[model.netPick] = $0 }
            }
            Text(Builder.netSub(model.netPick))
                .font(.system(size: 13))
                .foregroundStyle(Card.label2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 4)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { wide = $0 }
    }
}

struct ItemPicker: View {
    let items: [String]
    let pick: String
    let choose: (String) -> Void
    @State var open = false
    @State var find = ""
    @FocusState var focused: Bool

    var body: some View {
        HStack(spacing: 10) {
            Button { open = true } label: {
                HStack(spacing: 6) {
                    Text(pick).font(.system(size: 16, weight: .semibold))
                    Image(systemName: "chevron.down").font(.system(size: 12, weight: .semibold))
                }
            }
            .buttonStyle(CardPill(lit: open))
            .popover(isPresented: $open) { list.presentationCompactAdaptation(.popover) }
            Text("\(items.count) items").font(.system(size: 13)).foregroundStyle(Card.label2)
        }
    }

    var sorted: [String] { items.sorted { $0.localizedStandardCompare($1) == .orderedAscending } }
    var shown: [String] {
        if find.isEmpty {
            return sorted
        }
        guard let n = Int(find) else {
            return sorted.filter { $0.contains(find) }
        }
        return sorted.filter { $0.split { !$0.isNumber }.contains { Int($0) == n } }
    }
    var numeric: Bool { items.allSatisfy { Int($0) != nil } }

    var list: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(Card.label2)
                TextField("Search", text: $find)
                    .focused($focused)
                    .autocorrectionDisabled()
                    .digits(numeric)
                if !find.isEmpty {
                    Text("\(shown.count) of \(items.count)").font(.system(size: 13)).foregroundStyle(Card.label2)
                }
            }
            .padding(10)
            .background(Card.fill, in: RoundedRectangle(cornerRadius: 9))
            .padding(8)
            Rectangle().fill(Card.sep).frame(height: 1)
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(shown, id: \.self) { x in
                        Button { choose(x); open = false } label: { row(x) }.buttonStyle(.plain)
                        Rectangle().fill(Card.sep).frame(height: 1).padding(.leading, 14)
                    }
                }
            }
            .frame(height: min(360, CGFloat(shown.count) * (Card.touch + 1)))
        }
        .frame(width: 240)
        .onAppear { find = ""; focused = true }
        .onDisappear { find = "" }
    }

    func row(_ x: String) -> some View {
        HStack(spacing: 6) {
            Text(x == pick ? "✓" : "").frame(width: 16)
            Text(x)
            Spacer()
        }
        .font(.system(size: 16, weight: x == pick ? .semibold : .regular))
        .foregroundStyle(x == pick ? Card.blue : Color.primary)
        .padding(.horizontal, 12)
        .frame(minHeight: Card.touch)
        .contentShape(Rectangle())
    }
}

extension View {
    @ViewBuilder func digits(_ on: Bool) -> some View {
        #if os(iOS)
        keyboardType(on ? .numberPad : .default)
        #else
        self
        #endif
    }
}
