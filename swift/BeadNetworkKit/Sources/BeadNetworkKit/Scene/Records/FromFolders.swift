import Foundation

extension Records {
    func take(_ doc: Package.Doc) throws {
        let f = doc.scene, r = Self.root
        self[real: r, Field.Frame.constantR] = f.constantR
        self[real: r, Field.Frame.rho] = f.rho
        self[r, Field.Frame.phi] = f.maxIndexPhi
        self[r, Field.Frame.theta] = f.maxIndexTheta
        self[r, Field.Frame.tickMs] = f.tickMs ?? 0
        self[r, Field.Frame.tilt] = f.tiltPoints ?? 0
        if let s = f.sphere {
            self[r, Field.Frame.sphere] = 1
            for (w, v) in [(Field.Frame.x, s.x), (Field.Frame.y, s.y), (Field.Frame.z, s.z), (Field.Frame.radius, s.radius)] {
                self[real: r, w] = v
            }
        }
        if doc.nodes.isEmpty {
            for k in doc.numbers([]) {
                let s = make(.step)
                append(s, .steps, to: r)
                try takeNetwork(doc.steps[k]!, s)
            }
        } else {
            try takeNetwork(Package.Step(nodes: doc.nodes, steps: doc.steps), r)
        }
    }

    private func takeNetwork(_ s: Package.Step, _ at: Int) throws {
        var nodes: [String: Int] = [:], links: [Package.LinkRef: Int] = [:], after: [(Int, [Package.LinkRef])] = []
        _ = try Topology.validateNodeIDs(Array(s.nodes.keys))
        for id in Topology.sortedIDs(s.nodes) {
            let n = make(.node), f = s.nodes[id]!.file
            nodes[id] = n
            append(n, .nodes, to: at)
            try name(n, id)
            guard f.kind == Dispatch.kindPhiTheta else {
                throw Failure(description: "Records.take: node \(id) is a \"\(f.kind)\", and these records hold only \(Dispatch.kindPhiTheta) nodes")
            }
            guard let at = f.at else {
                throw Failure(description: "Records.take: node \"\(id)\" has no polar — a φ, θ node is placed on the scene sphere by its own polar, and has nowhere to stand without one")
            }
            self[n, Field.Node.has] = 1
            self[real: n, Field.Node.at] = at.phi
            self[real: n, Field.Node.at + 1] = at.theta
            self[real: n, Field.Node.at + 2] = at.r
            if let a = f.ref {
                Links.mustBeRefCount(id, Links.Ref(phi: a.phi, theta: a.theta, s: a.s))
                self[n, Field.Node.hasRef] = 1
                self[n, Field.Node.ref] = a.phi
                self[n, Field.Node.ref + 1] = a.theta
                self[n, Field.Node.ref + 2] = a.s
            }
        }
        var steps: [(Package.Step, Int)] = []
        func walk(_ s: Package.Step, _ i: Int) throws {
            steps.append((s, i))
            for (to, node) in s.nodes.sorted(by: { $0.key < $1.key }) {
                for (from, f) in node.links.sorted(by: { $0.key < $1.key }) {
                    let ref = Package.LinkRef(from: from, to: to)
                    guard let a = nodes[from], let b = nodes[to], links[ref] == nil else {
                        throw Failure(description: "Records.take: link \(ref.name) is saved twice, or one of its nodes is missing")
                    }
                    let l = make(.link)
                    links[ref] = l
                    join(l, from: a, to: b)
                    append(l, .held, to: at)
                    setIndex(l, Field.Link.phi, Package.Index(phi: f.phi, theta: f.theta, r: f.r))
                    self[l, Field.Link.s] = f.s
                    after.append((l, f.followers ?? []))
                }
            }
            for k in s.steps.keys.sorted() {
                let c = make(.step)
                append(c, .steps, to: i)
                try walk(s.steps[k]!, c)
            }
        }
        try walk(s, at)
        for (l, refs) in after {
            for ref in refs {
                guard let f = links[ref], self[f, Line.followers.owner] == 0 else {
                    throw Failure(description: "Records.take: \(ref.name) comes after \(self.ref(l).name), but it is missing or already comes after another link")
                }
                append(f, .followers, to: l)
            }
        }
        for (s, i) in steps {
            try takeStep(s, i, links)
        }
    }

    private func takeStep(_ s: Package.Step, _ i: Int, _ links: [Package.LinkRef: Int]) throws {
        let f = s.file
        try name(i, f.name ?? "")
        setIndex(i, Field.Step.lock, f.locks)
        setIndex(i, Field.Step.on, Package.Index(phi: f.lockOn.phi ? 1 : 0, theta: f.lockOn.theta ? 1 : 0, r: f.lockOn.r ? 1 : 0))
        self[i, Field.Step.both] = f.both ? 1 : 0
        self[i, Field.Step.scale] = f.playScale
        self[i, Field.Step.s] = f.s ?? 0
        var amounts = s.amounts
        func turn(_ ref: Package.LinkRef, _ a: Package.AmountFile?, _ line: Line) throws {
            guard let l = links[ref] else {
                throw Failure(description: "Records.take: step \"\(f.name ?? "")\" turns \(ref.name), and there is no such link")
            }
            let t = make(.turn)
            append(t, line, to: i)
            append(t, .uses, to: l)
            if let a {
                self[t, Field.Turn.has] = 1
                setIndex(t, Field.Turn.d, a.d)
                setIndex(t, Field.Turn.inc, a.inc)
            }
        }
        for ref in f.turns ?? [] {
            try turn(ref, amounts.removeValue(forKey: ref.from + "To" + ref.to), .turns)
        }
        for (_, a) in amounts.sorted(by: { $0.key < $1.key }) {
            try turn(Package.LinkRef(from: a.from, to: a.to), a, .loose)
        }
    }
}
