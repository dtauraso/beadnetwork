import SwiftUI

extension Builder.Model {
    public var moveTargets: [[Int]] {
        var out: [[Int]] = scene.top == 0 ? [[]] : []
        func walk(_ p: [Int]) {
            for k in doc.numbers(p) {
                out.append(p + [k])
                walk(p + [k])
            }
        }
        walk([])
        return out
    }

    public func pathLabel(_ p: [Int]) -> String {
        if p.isEmpty {
            return "the scene"
        }
        return "step " + p.indices.map { i in
            let name = doc.step(Array(p.prefix(i + 1)))?.file.name ?? ""
            return name.isEmpty ? "\(p[i])" : "\(p[i]) (\(name))"
        }.joined(separator: " / ")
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
                        ForEach(model.moveTargets, id: \.self) { p in
                            let why = model.cannotMove(l, to: p)
                            Button(why.map { model.pathLabel(p) + " — " + $0 } ?? model.pathLabel(p)) {
                                model.moveLink(l, to: p)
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
