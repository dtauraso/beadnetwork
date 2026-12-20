import SwiftUI

extension Builder.Model {
    public func tailTargets(_ l: Link.Link) -> [String] {
        nodes.filter { id in id != l.to && !links.contains { $0.from == l.to && $0.to == id } }
    }

    public func tailTarget(_ l: Link.Link) -> String? {
        tailTo.flatMap { tailTargets(l).contains($0) ? $0 : nil }
    }
}

struct ChainTargets: View {
    let model: Builder.Model
    let link: Link.Link

    var body: some View {
        let to = model.tailTarget(link)
        HStack(alignment: .top, spacing: 8) {
            Text("to")
                .font(.system(size: 16))
                .frame(width: 32, alignment: .leading).frame(minHeight: Card.touch)
            FlowChips(chips: [Chip(label: "new \(model.nextID)", lit: to == nil) { model.tailTo = nil }]
                + model.tailTargets(link).map { id in
                    Chip(label: id, lit: to == id) { model.tailTo = id }
                })
            Spacer(minLength: 0)
        }
        .cardCell()
    }
}
