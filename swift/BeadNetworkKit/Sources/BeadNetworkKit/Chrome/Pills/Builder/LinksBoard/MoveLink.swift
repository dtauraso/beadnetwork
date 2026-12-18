import SwiftUI

extension Builder.Model {
    public var otherTops: [Int] { Scenes.topSteps(doc).filter { $0 != scene.top } }

    public func topLabel(_ top: Int) -> String {
        let name = doc.steps[top]?.file.name ?? ""
        return name.isEmpty ? "step \(top)" : "step \(top) · \(name)"
    }

    public func cannotMove(_ l: Link.Link, to top: Int) -> String? {
        let there = doc.nodes(top)
        for id in [l.from, l.to] where there[id] == nil {
            return "step \(top) has no node \(id)"
        }
        if there[l.to]?.links[l.from] != nil {
            return "step \(top) already has \(l.name)"
        }
        return nil
    }

    public func moveLink(_ l: Link.Link, to top: Int) {
        if let why = cannotMove(l, to: top) {
            refused = "\(l.name) stays: \(why)"
            return
        }
        let moved = Package.InFile(phi: l.delta.phi, theta: l.delta.theta, r: l.delta.r, s: l.delta.s)
        unlink(l.from, l.to)
        scene.live.edit { d in
            d.editNodes(top) { $0[l.to]?.links[l.from] = moved }
        }
    }
}

struct MoveLinks: View {
    let model: Builder.Model

    var body: some View {
        NetworkCard.box("move a link", "to another top-level step that has both its nodes") {
            ForEach(model.links, id: \.name) { l in
                HStack {
                    Text(l.name).font(.system(size: 16, weight: .semibold))
                    Spacer()
                    Menu {
                        ForEach(model.otherTops, id: \.self) { top in
                            let why = model.cannotMove(l, to: top)
                            Button(why.map { model.topLabel(top) + " — " + $0 } ?? model.topLabel(top)) {
                                model.moveLink(l, to: top)
                            }
                            .disabled(why != nil)
                        }
                    } label: {
                        Text("move to…").font(.system(size: 16)).frame(minHeight: Card.touch)
                    }
                }
                .cardCell()
            }
        }
    }
}
