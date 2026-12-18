import SwiftUI

extension Builder.Model {
    public func stepLabel(_ p: [Int]) -> String {
        guard let k = p.last else {
            return "the scene"
        }
        let name = doc.step(p)?.file.name ?? ""
        return name.isEmpty ? "step \(k)" : "step \(k) · \(name)"
    }

    public func pathLabel(_ p: [Int]) -> String {
        p.isEmpty ? "the scene" : "step " + p.map(String.init).joined(separator: "/")
    }

    func topOf(_ p: [Int]) -> Int { scene.top == 0 || p.isEmpty ? 0 : p[0] }

    public func cannotMove(_ l: Link.Link, to p: [Int]) -> String? {
        if p == (holders[l.name] ?? steps.base) {
            return "it is here"
        }
        let there = doc.nodes(topOf(p))
        for id in [l.from, l.to] where there[id] == nil {
            return "\(pathLabel([topOf(p)])) has no node \(id)"
        }
        if doc.nodes(at: p)[l.to]?.links[l.from] != nil {
            return "it already has \(l.name)"
        }
        return nil
    }

    public func moveLink(_ l: Link.Link, to p: [Int]) {
        if let why = cannotMove(l, to: p) {
            refused = "\(l.name) stays: \(why)"
            return
        }
        let was = holders[l.name] ?? steps.base
        let moved = Package.InFile(phi: l.delta.phi, theta: l.delta.theta, r: l.delta.r, s: l.delta.s)
        removeEdges { $0.from == l.from && $0.to == l.to }
        open.remove(l.name)
        quietStop(l.name)
        scene.live.edit { d in
            d.editNodes(at: was) { Package.apply(&$0, .unpair(from: l.from, to: l.to)) }
            d.editNodes(at: p) { $0[l.to, default: Package.Node()].links[l.from] = moved }
        }
        syncPairs()
    }
}

struct MoveLinks: View {
    let model: Builder.Model

    var body: some View {
        NetworkCard.box("move a link", "to any step; it runs while that step or one inside it is open") {
            ForEach(model.links, id: \.name) { l in
                HStack {
                    Text(l.name).font(.system(size: 16, weight: .semibold))
                    Spacer()
                    Menu {
                        if model.scene.top == 0 {
                            MoveTarget(model: model, link: l, to: [], label: model.stepLabel([]))
                        }
                        StepTargets(model: model, link: l, under: [])
                    } label: {
                        Text("move to…").font(.system(size: 16)).frame(minHeight: Card.touch)
                    }
                }
                .cardCell()
            }
        }
    }
}

struct MoveTarget: View {
    let model: Builder.Model
    let link: Link.Link
    let to: [Int]
    let label: String

    var body: some View {
        let why = model.cannotMove(link, to: to)
        Button(why.map { label + " — " + $0 } ?? label) {
            model.moveLink(link, to: to)
        }
        .disabled(why != nil)
    }
}

struct StepTargets: View {
    let model: Builder.Model
    let link: Link.Link
    let under: [Int]

    var body: some View {
        ForEach(model.doc.numbers(under), id: \.self) { k in
            let p = under + [k]
            if model.doc.numbers(p).isEmpty {
                MoveTarget(model: model, link: link, to: p, label: model.stepLabel(p))
            } else {
                Menu(model.stepLabel(p)) {
                    MoveTarget(model: model, link: link, to: p, label: "this step · " + model.pathLabel(p))
                    StepTargets(model: model, link: link, under: p)
                }
            }
        }
    }
}
