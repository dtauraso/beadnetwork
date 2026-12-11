import Foundation

extension BeadAnimation {
    struct Target: Sendable {
        let inbox: AsyncStream<NodeRun.KindMsg>.Continuation
        let port: String
    }

    struct Animation: Sendable {
        let id: String
        let inbox: AsyncStream<NodeRun.AnimMsg>
        let targets: [String: Target]
        let publish: Block.Inbox.Continuation
        let slotMs: Double
        let edges: [EdgeTable.Edge]

        init(id: String, inbox: AsyncStream<NodeRun.AnimMsg>, edges: [EdgeTable.Edge], targets: [String: Target], publish: Block.Inbox.Continuation, clockDivisor: Double) {
            self.id = id
            self.inbox = inbox
            self.edges = edges
            self.targets = targets
            self.publish = publish
            slotMs = Double(clock.msPerTick * lattice.pulsesPerSlot) * max(clockDivisor, 1e-9)
        }

        func run() async {
            var lines = Dictionary(uniqueKeysWithValues: edges.map {
                ($0.handle, BeadLine(owner: id, edge: $0.label, target: $0.target, targetPort: $0.targetPort))
            })
            var geom: [String: Placement] = [:]
            var at: Int64?
            let sp = Trace.signposter(Trace.node(id))
            for await msg in inbox {
                switch msg {
                case .geom(let h, let p):
                    geom[h] = p
                case .place(let h, let v):
                    guard let p = geom[h] else {
                        preconditionFailure("BeadAnimation.Animation: node \(id) placed a bead on \(h) before its geometry task told it that edge's segment and step count — the geometry task derives every out-edge before the first pulse reaches the kind, so a kind cannot place first")
                    }
                    lines[h]?.place(v, p)
                    shown(lines)
                case .clear:
                    for h in lines.keys {
                        lines[h]?.clear()
                    }
                    shown(lines)
                case .pulse(let pulse):
                    let slot = Int64(pulse.scaledMs / slotMs)
                    var now = at ?? slot
                    if now >= slot {
                        at = now
                        continue
                    }
                    while now < slot {
                        now += 1
                        let s = sp.beginInterval("bead step", "slot \(now)")
                        defer { sp.endInterval("bead step", s) }
                        for h in lines.keys {
                            guard let t = targets[h] else { continue }
                            lines[h]?.step { v in
                                NodeRun.send(t.inbox, .bead(port: t.port, value: v), "BeadAnimation.Animation.deliver")
                            }
                        }
                    }
                    at = now
                    shown(lines)
                }
            }
        }

        func shown(_ lines: [String: BeadLine]) {
            let beads = lines.keys.sorted().flatMap { lines[$0]?.shown ?? [] }
            NodeRun.send(publish, .beads(id: id, beads), "BeadAnimation.Animation.shown")
        }
    }
}
