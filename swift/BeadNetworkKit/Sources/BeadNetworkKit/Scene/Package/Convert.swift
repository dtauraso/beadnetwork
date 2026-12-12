import Foundation

extension Package {
    static func index(_ i: polarindex.Index) -> Index { Index(phi: i.phi, theta: i.theta, r: i.r) }

    static func offset(_ o: polarindex.Offset) -> Index { Index(phi: o.phi, theta: o.theta, r: o.r) }

    static func oldScene(_ scene: URL, _ sc: polarindex.SceneConstants) -> SceneFile {
        var f = SceneFile(constantR: sc.constantR, rho: Scenes.loadRho(scene), maxIndexPhi: sc.maxIndexPhi, maxIndexTheta: sc.maxIndexTheta)
        let fm = FileManager.default
        if fm.fileExists(atPath: Scenes.tickMsFilePath(scene).path) {
            f.tickMs = Scalar.load(Scenes.tickMsFilePath(scene), clock.msPerTick, 1)
        }
        if fm.fileExists(atPath: TiltRing.path(scene).path) {
            f.tiltPoints = Int(TiltRing.load(scene))
        }
        if let s = Startup.loadSceneSphere(scene) {
            f.sphere = Sphere(x: s.center.x, y: s.center.y, z: s.center.z, radius: s.radius)
        }
        return f
    }

    static func oldKindNodes(_ scene: URL, _ sc: polarindex.SceneConstants) throws -> [String: Node] {
        var out: [String: Node] = [:]
        let nodesDir = Files.nodesDir(scene)
        for n in try Topology.loadKindNodes(scene, sc) {
            var node = Node(file: NodeFile(kind: n.type, index: index(polarindex.compose(n.base, n.drag, sc)),
                                           repeats: n.data.repeats ? true : nil, held: n.data.held))
            node.sends = n.data.initList
            for e in n.edges {
                let kind = Files.read(nodesDir.appending(path: "\(n.id)/edges/\(e.label)/kind.bin"), as: String.self) ?? "chain"
                node.edges[e.label] = EdgeFile(target: e.target, kind: kind, handle: e.handle, targetPort: e.targetPort, offset: offset(e.delta))
            }
            out[n.id] = node
        }
        return out
    }

    static func oldPlaceNodes(_ spec: Topology.Spec) -> [String: Node] {
        var out: [String: Node] = [:]
        for n in spec.nodes {
            var node = Node(file: NodeFile(kind: n.type, at: n.at.map { At(phi: $0.phi, theta: $0.theta, r: $0.r) },
                                           ref: Ref(phi: n.ref.phi, theta: n.ref.theta, s: n.ref.s)))
            for l in spec.links where l.to == n.id {
                node.links[l.from] = InFile(phi: l.delta.phi, theta: l.delta.theta, r: l.delta.r, s: l.delta.s)
                if spec.selected[n.id] == l.name {
                    node.file.selected = l.from
                }
            }
            out[n.id] = node
        }
        return out
    }

    static func oldS(_ root: URL) -> Int {
        var top = Scalar.load(Scenes.sFilePath(root), 1, 1)
        let ids = (try? FileManager.default.contentsOfDirectory(atPath: Files.nodesDir(root).path)) ?? []
        for id in ids {
            let (drag, base) = Files.placeDirs(Files.nodeDir(root, id))
            for dir in [drag, base] {
                if let s = Files.read(dir.appending(path: Files.fileS), as: Int.self) {
                    top = max(top, Link.shownS(s))
                }
            }
        }
        return top
    }

    static func oldStep(_ dir: URL) -> Step {
        let st = StepStore.readStep(dir)
        var s = Step(file: StepFile(locks: Index(phi: st.lockAll.phi, theta: st.lockAll.theta, r: st.lockAll.r),
                                    lockOn: Lock(phi: st.on.phi, theta: st.on.theta, r: st.on.r),
                                    both: st.both, playScale: st.playScale))
        if let name = Files.read(dir.appending(path: StepStore.fileStepName), as: String.self), !name.isEmpty {
            s.file.name = name
        }
        for (e, a) in StepStore.readAmounts(dir) {
            let f = AmountFile(from: e.from, to: e.to, d: Index(phi: a.d.phi, theta: a.d.theta, r: a.d.r),
                               inc: Index(phi: a.inc.phi, theta: a.inc.theta, r: a.inc.r))
            s.amounts[amountName(f)] = f
        }
        for k in StepStore.readStepNumbers(dir) {
            s.steps[k] = oldStep(StepStore.stepDir(dir, k))
        }
        return s
    }

    public static func convert(_ scene: URL) throws -> Doc {
        try Scenes.oldSequences(scene)
        let sc = try Scenes.loadSceneFrame(scene)
        var doc = Doc(scene: oldScene(scene, sc))
        if FileManager.default.fileExists(atPath: Files.nodesDir(scene).path) {
            if Startup.isNetwork(scene) {
                doc.nodes = try oldKindNodes(scene, sc)
            } else {
                doc.nodes = oldPlaceNodes(try Topology.loadTree(scene))
            }
            return doc
        }
        for k in Scenes.topSteps(scene) {
            let dir = Scenes.topStepDir(scene, k)
            var step = oldStep(dir)
            step.file.s = oldS(dir)
            step.nodes = oldPlaceNodes(try Topology.loadTree(scene, step: dir))
            doc.steps[k] = step
        }
        return doc
    }
}
