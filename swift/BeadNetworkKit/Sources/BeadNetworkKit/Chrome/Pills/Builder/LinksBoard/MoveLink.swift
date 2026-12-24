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

    func hold(_ name: String, _ p: [Int]) {
        guard let l = all[name] else {
            return
        }
        holders[name] = p
        pairs[name]?.send(.hold(Package.linkFile(Package.dir(scene.path, p), l.from, l.to)))
    }

    public func moveLink(_ l: Link.Link, to p: [Int]) {
        if let why = cannotMove(l, to: p) {
            refused = "\(l.name) stays: \(why)"
            return
        }
        let leaves = topOf(p) != scene.top, was = leaves ? stepsTurning(l.ref) : []
        hold(l.name, p)
        if leaves {
            detach(l.ref)
            forget(l.name)
            dropEmpty(was)
        }
        rereadSteps()
    }
}

struct MoveRow: View {
    let model: Builder.Model
    let link: Link.Link

    var body: some View {
        HStack {
            Text(link.name).font(.system(size: 16, weight: .semibold))
            Text("in " + model.pathLabel(model.holders[link.name] ?? model.steps.base))
                .font(.system(size: 14)).foregroundStyle(Card.label2)
            Spacer()
            Menu {
                if model.scene.top == 0 {
                    MoveTarget(model: model, link: link, to: [], label: model.stepLabel([]))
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
