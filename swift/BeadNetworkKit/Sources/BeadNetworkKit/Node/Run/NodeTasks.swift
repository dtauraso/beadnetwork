import Foundation

public protocol Kind: Sendable {
    mutating func step(_ tick: Int64, _ ports: inout BeadAnimation.Ports)
}

extension NodeRun {
    struct KindTask: Sendable {
        let inbox: AsyncStream<KindMsg>
        var kind: any Kind
        var ports: BeadAnimation.Ports

        func run() async {
            var k = kind
            var p = ports
            var last: Int64?
            let log = Trace.log(Trace.node(p.id))
            let sp = Trace.signposter(Trace.node(p.id))
            for await msg in inbox {
                switch msg {
                case .bead(let port, let v):
                    log.debug("recv \(port, privacy: .public) \(v)")
                    p.take(port, v)
                case .outSteps(let h, let s):
                    p.steps[h] = s
                case .pulse(let pulse):
                    let t = pulse.tick
                    if last == t {
                        continue
                    }
                    last = t
                    let s = sp.beginInterval("step", "tick \(t)")
                    k.step(t, &p)
                    sp.endInterval("step", s)
                }
            }
        }
    }

    struct GeomTask: Sendable {
        var node: Topology.KindNode
        let nodeDir: URL
        let kinds: [String: String]
        let center: Vectors.Vec3
        let constants: polarindex.SceneConstants
        let inbox: AsyncStream<GeomMsg>
        let toKind: AsyncStream<KindMsg>.Continuation
        let toAnim: AsyncStream<AnimMsg>.Continuation
        let publish: Block.Inbox.Continuation
        let partners: [String: AsyncStream<GeomMsg>.Continuation]

        func run() async {
            var g = self
            for await msg in inbox {
                switch msg {
                case .derive:
                    g.derive()
                case .drag(let target):
                    g.drag(target)
                case .neighborMoved(let sender, let d):
                    g.neighborMoved(sender, d)
                }
            }
        }

        var selfIdx: polarindex.Index {
            polarindex.compose(node.base, node.drag, constants)
        }

        mutating func drag(_ target: Vectors.Vec3) {
            let have = selfIdx
            let targetIdx = polarindex.measureIndex(polar.cart2polar(target.sub(center)), constants)
            let moved = polarindex.compose(have, polarindex.delta(targetIdx, have), constants)
            let d = polarindex.delta(moved, have)
            if d == polarindex.Offset() {
                return
            }
            for i in node.edges.indices {
                node.edges[i].drag = polarindex.sum(node.edges[i].drag, polarindex.neg(d))
                persist(node.edges[i])
            }
            node.drag = polarindex.delta(moved, node.base)
            let dir = Files.placeDirs(nodeDir).drag
            write(dir, "", node.drag)
            derive()
            for (id, p) in partners {
                NodeRun.send(p, .neighborMoved(sender: node.id, delta: d), "NodeRun.GeomTask.drag \(node.id) -> \(id)")
            }
        }

        mutating func neighborMoved(_ sender: String, _ d: polarindex.Offset) {
            var any = false
            for i in node.edges.indices where node.edges[i].target == sender {
                node.edges[i].drag = polarindex.sum(node.edges[i].drag, d)
                persist(node.edges[i])
                any = true
            }
            if any {
                derive()
            }
        }

        func persist(_ e: EdgeTable.Edge) {
            write(nodeDir.appending(path: "drag/edges/\(e.label)", directoryHint: .isDirectory), "", e.drag)
        }

        func write(_ dir: URL, _ prefix: String, _ o: polarindex.Offset) {
            do {
                try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
                try Files.writeAtomicIfChanged(dir.appending(path: "\(prefix)index-phi.bin"), o.phi)
                try Files.writeAtomicIfChanged(dir.appending(path: "\(prefix)index-theta.bin"), o.theta)
                try Files.writeAtomicIfChanged(dir.appending(path: "\(prefix)index-r.bin"), o.r)
            } catch {
                preconditionFailure("NodeRun.GeomTask.write: node \(node.id) could not persist its drag to \(dir.path): \(error)")
            }
        }

        func derive() {
            let selfIdx = self.selfIdx
            let selfCenter = EdgeGeom.worldPos(center, selfIdx, constants)
            NodeRun.send(publish, .node(id: node.id, Block.NodeShown(kind: node.type, center: selfCenter, radius: Geom.nodeRadius(node.type))), "NodeRun.GeomTask.derive")
            var segments: [Vectors.Segment] = []
            for e in node.edges {
                guard let targetKind = kinds[e.target] else {
                    preconditionFailure("NodeRun.GeomTask.derive: node \(node.id)'s edge \(e.label) aims at node \(e.target), which the scene does not hold — the loader refuses such an edge before any task starts")
                }
                let targetIdx = polarindex.compose(selfIdx, e.delta, constants)
                let d = EdgeGeom.derive(selfCenter, node.type, EdgeGeom.worldPos(center, targetIdx, constants), targetKind)
                segments.append(d.segment)
                NodeRun.send(toAnim, .geom(handle: e.handle, BeadAnimation.Placement(steps: d.steps, slotR: constants.constantR, segment: d.segment)), "NodeRun.GeomTask.derive")
                NodeRun.send(toKind, .outSteps(handle: e.handle, steps: d.steps), "NodeRun.GeomTask.derive")
            }
            NodeRun.send(publish, .edges(id: node.id, segments), "NodeRun.GeomTask.derive")
        }
    }
}
