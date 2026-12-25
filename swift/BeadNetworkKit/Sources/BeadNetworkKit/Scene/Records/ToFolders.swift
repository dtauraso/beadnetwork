extension Records {
    var frame: Package.SceneFile {
        let r = Self.root, tick = self[r, Field.Frame.tickMs], tilt = self[r, Field.Frame.tilt]
        var f = Package.SceneFile(constantR: self[real: r, Field.Frame.constantR], rho: self[real: r, Field.Frame.rho],
                                  maxIndexPhi: self[r, Field.Frame.phi], maxIndexTheta: self[r, Field.Frame.theta])
        f.tickMs = tick == 0 ? nil : tick
        f.tiltPoints = tilt == 0 ? nil : tilt
        if self[r, Field.Frame.sphere] == 1 {
            f.sphere = Package.Sphere(x: self[real: r, Field.Frame.x], y: self[real: r, Field.Frame.y],
                                      z: self[real: r, Field.Frame.z], radius: self[real: r, Field.Frame.radius])
        }
        return f
    }

    var doc: Package.Doc {
        let r = step(Self.root)
        return Package.Doc(scene: frame, nodes: r.nodes, steps: r.steps)
    }

    func step(_ i: Int) -> Package.Step {
        let on = index(i, Field.Step.on), s = self[i, Field.Step.s], name = text(i)
        var f = Package.StepFile()
        f.name = name.isEmpty ? nil : name
        f.locks = index(i, Field.Step.lock)
        f.lockOn = Package.Lock(phi: on.phi == 1, theta: on.theta == 1, r: on.r == 1)
        f.both = self[i, Field.Step.both] == 1
        f.playScale = self[i, Field.Step.scale]
        f.s = s == 0 ? nil : s
        f.turns = all(i, .turns).map { ref(self[$0, Line.uses.owner]) }
        var out = Package.Step(file: f)
        for t in all(i, .turns) + all(i, .loose) where self[t, Field.Turn.has] == 1 {
            let l = ref(self[t, Line.uses.owner])
            out.amounts[l.from + "To" + l.to] = Package.AmountFile(from: l.from, to: l.to, d: index(t, Field.Turn.d), inc: index(t, Field.Turn.inc))
        }
        each(i, .nodes) { out.nodes[text($0)] = Package.Node(file: node($0)) }
        each(i, .held) { l in
            let r = ref(l), d = index(l, Field.Link.phi)
            var f = Package.InFile(phi: d.phi, theta: d.theta, r: d.r, s: self[l, Field.Link.s])
            f.followers = all(l, .followers).map(ref)
            out.nodes[r.to, default: Package.Node()].links[r.from] = f
        }
        for (k, c) in all(i, .steps).enumerated() {
            out.steps[k + 1] = step(c)
        }
        return out
    }

    func node(_ n: Int) -> Package.NodeFile {
        var f = Package.NodeFile(kind: Dispatch.kindPhiTheta)
        if self[n, Field.Node.has] == 1 {
            f.at = Package.At(phi: self[real: n, Field.Node.at], theta: self[real: n, Field.Node.at + 1], r: self[real: n, Field.Node.at + 2])
        }
        if self[n, Field.Node.hasRef] == 1 {
            f.ref = Package.Ref(phi: self[n, Field.Node.ref], theta: self[n, Field.Node.ref + 1], s: self[n, Field.Node.ref + 2])
        }
        return f
    }
}
