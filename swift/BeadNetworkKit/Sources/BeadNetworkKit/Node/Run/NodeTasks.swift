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
            for await msg in inbox {
                switch msg {
                case .bead(let port, let v):
                    p.take(port, v)
                case .outSteps(let h, let s):
                    p.steps[h] = s
                case .pulse(let pulse):
                    let t = pulse.tick
                    if last == t {
                        continue
                    }
                    last = t
                    k.step(t, &p)
                }
            }
        }
    }

    struct GeomTask: Sendable {
        let node: Topology.KindNode
        let kinds: [String: String]
        let center: Vectors.Vec3
        let constants: polarindex.SceneConstants
        let inbox: AsyncStream<GeomMsg>
        let toKind: AsyncStream<KindMsg>.Continuation
        let toAnim: AsyncStream<AnimMsg>.Continuation
        let publish: Block.Inbox.Continuation

        func run() async {
            for await msg in inbox {
                switch msg {
                case .derive:
                    derive()
                }
            }
        }

        func derive() {
            let selfIdx = polarindex.compose(node.base, node.drag, constants)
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
