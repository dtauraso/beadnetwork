import SwiftUI

extension Builder.Model {
    private func node(_ id: String, in top: Int) -> Int {
        var n = r[top, Line.nodes.first]
        while n != 0 && r.text(n) != id {
            n = r[n, Line.nodes.after]
        }
        return n
    }

    private func joins(_ a: Int, _ b: Int) -> Bool {
        var l = r[a, Line.out.first]
        while l != 0 && r.to(l) != b {
            l = r[l, Line.out.after]
        }
        return l != 0
    }

    func cannotMove(_ l: Int, to s: Int) -> String? {
        if s == r[l, Line.held.owner] {
            return "it is here"
        }
        let top = r.top(s)
        if top == steps.top {
            return nil
        }
        let ref = r.ref(l), a = node(ref.from, in: top), b = node(ref.to, in: top)
        if a == 0 || b == 0 {
            return "\(steps.pathLabel(top)) has no node \(a == 0 ? ref.from : ref.to)"
        }
        return joins(a, b) ? "\(steps.pathLabel(top)) already has \(ref.name)" : nil
    }

    func moveLink(_ l: Int, to s: Int) {
        let ref = r.ref(l)
        if let why = cannotMove(l, to: s) {
            steps.refused = "\(ref.name) stays: \(why)"
            return
        }
        r.append(l, .held, to: s)
        let top = r.top(s)
        if top == steps.top {
            return
        }
        let was = r.all(l, .uses).map { r[$0, Line.turns.owner] }
        stopPair(l)
        r.each(l, .uses, r.dropTurn)
        r.each(l, .followers) { r.cut($0, .followers) }
        r.cut(l, .followers)
        r.append(l, .out, to: node(ref.from, in: top))
        r.append(l, .into, to: node(ref.to, in: top))
        for s in was.reversed() where s != 0 {
            dropEmpty(s)
        }
    }
}

struct MoveRow: View {
    let model: Builder.Model
    let link: Int

    var body: some View {
        HStack {
            Text(model.r.ref(link).name).font(.system(size: 16, weight: .semibold))
            Text("in " + model.steps.pathLabel(model.r[link, Line.held.owner]))
                .font(.system(size: 14)).foregroundStyle(Card.label2)
            Spacer()
            Menu {
                if model.scene.top == Records.root {
                    MoveTarget(model: model, link: link, to: Records.root, label: "the scene")
                }
                StepTargets(model: model, link: link, under: Records.root)
            } label: {
                Text("move to…").font(.system(size: 16)).frame(minHeight: Card.touch)
            }
        }
        .cardCell()
    }
}

struct MoveTarget: View {
    let model: Builder.Model
    let link: Int
    let to: Int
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
    let link: Int
    let under: Int

    var body: some View {
        ForEach(Array(model.r.all(under, .steps).enumerated()), id: \.element) { i, s in
            if model.r.isLeaf(s) {
                MoveTarget(model: model, link: link, to: s, label: model.steps.label(s, i + 1))
            } else {
                Menu(model.steps.label(s, i + 1)) {
                    MoveTarget(model: model, link: link, to: s, label: "this step · " + model.steps.pathLabel(s))
                    StepTargets(model: model, link: link, under: s)
                }
            }
        }
    }
}
