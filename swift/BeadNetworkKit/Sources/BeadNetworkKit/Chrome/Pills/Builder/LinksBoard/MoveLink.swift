import SwiftUI

extension Builder.Steps {
    func stepLabel(_ p: [Int]) -> String {
        guard let k = p.last else {
            return "the scene"
        }
        let name = doc.step(p)?.file.name ?? ""
        return name.isEmpty ? "step \(k)" : "step \(k) · \(name)"
    }

    func pathLabel(_ p: [Int]) -> String {
        p.isEmpty ? "the scene" : "step " + p.map(String.init).joined(separator: "/")
    }

    func topOf(_ p: [Int]) -> Int { scene.top == 0 || p.isEmpty ? 0 : p[0] }

    func cannotMove(_ l: Link.Link, to p: [Int]) -> String? {
        if p == (holders[l.name] ?? base) {
            return "it is here"
        }
        if topOf(p) == scene.top {
            return nil
        }
        let top = Package.dir(scene.path, [topOf(p)]), fm = FileManager.default
        for id in [l.from, l.to] where !fm.fileExists(atPath: Package.nodeFile(top, id).path) {
            return "\(pathLabel([topOf(p)])) has no node \(id)"
        }
        for q in doc.world([topOf(p)]) where fm.fileExists(atPath: Package.linkFile(Package.dir(scene.path, q), l.from, l.to).path) {
            return "\(pathLabel(q)) already has \(l.name)"
        }
        return nil
    }
}

extension Builder.Model {
    func hold(_ name: String, _ p: [Int]) {
        guard let l = all[name] else {
            return
        }
        steps.holders[name] = p
        pairs[name]?.send(.hold(Package.linkFile(Package.dir(scene.path, p), l.from, l.to)))
    }

    public func moveLink(_ l: Link.Link, to p: [Int]) {
        if let why = steps.cannotMove(l, to: p) {
            steps.refused = "\(l.name) stays: \(why)"
            return
        }
        let leaves = steps.topOf(p) != scene.top, was = leaves ? steps.stepsTurning(l.ref) : []
        hold(l.name, p)
        if leaves {
            detach(l.ref)
            forget(l.name)
            steps.dropEmpty(was)
        }
        steps.rereadSteps()
    }
}

struct MoveRow: View {
    let model: Builder.Model
    let link: Link.Link

    var body: some View {
        HStack {
            Text(link.name).font(.system(size: 16, weight: .semibold))
            Text("in " + model.steps.pathLabel(model.steps.holders[link.name] ?? model.steps.base))
                .font(.system(size: 14)).foregroundStyle(Card.label2)
            Spacer()
            Menu {
                if model.scene.top == 0 {
                    MoveTarget(model: model, link: link, to: [], label: model.steps.stepLabel([]))
                }
                StepTargets(model: model, link: link, under: [])
            } label: {
                Text("move to…").font(.system(size: 16)).frame(minHeight: Card.touch)
            }
        }
        .cardCell()
    }
}

struct MoveTarget: View {
    let model: Builder.Model
    let link: Link.Link
    let to: [Int]
    let label: String

    var body: some View {
        let why = model.steps.cannotMove(link, to: to)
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
        let steps = model.steps
        ForEach(steps.doc.numbers(under), id: \.self) { k in
            let p = under + [k]
            if steps.doc.numbers(p).isEmpty {
                MoveTarget(model: model, link: link, to: p, label: steps.stepLabel(p))
            } else {
                Menu(steps.stepLabel(p)) {
                    MoveTarget(model: model, link: link, to: p, label: "this step · " + steps.pathLabel(p))
                    StepTargets(model: model, link: link, under: p)
                }
            }
        }
    }
}
