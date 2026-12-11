import Foundation
import os

public enum PhiTheta {
    public struct BuildError: Error, CustomStringConvertible {
        public let description: String
    }

    static let log = Logger(subsystem: "BeadNetwork", category: "PhiTheta")

    public struct Node: Sendable {
        let inbox: Links.Inbox
        let mesh: Links.Mesh
        let toPairs: Pairs.Inbox.Continuation
        var peer: Links.Peer
        var refused = ""
        var tickMs: Int
        let persistRoot: URL?

        public init(id: String, seed: Links.Seed, inbox: Links.Inbox, mesh: Links.Mesh, toPairs: Pairs.Inbox.Continuation, persistRoot: URL? = nil) throws {
            if seed.places[id] == nil {
                throw BuildError(description: "PhiTheta: node \"\(id)\" has no float place (base/at-r.bin, at-phi.bin, at-theta.bin) — a links node is placed on the scene sphere by its own place, and has nowhere to stand without one")
            }
            self.inbox = inbox
            self.mesh = mesh
            self.toPairs = toPairs
            self.persistRoot = persistRoot
            peer = Links.Peer(id: id, seed: seed)
            tickMs = max(seed.tickMs, 1)
            breadcrumb("built", "node=\(id) s=\(peer.s) in=\(peer.ins.map(\.name))")
        }

        public func run() async {
            var n = self
            n.publish("")
            for await msg in inbox {
                switch msg {
                case .read(let c):
                    c.resume(returning: Links.State(node: n.peer.node, refused: n.refused))
                    n.refused = ""
                case .setTickMs(let v):
                    n.tickMs = max(v, 1)
                case .pulse:
                    break
                case .amount, .select, .setS, .setRef, .connect, .disconnect:
                    n.peer.handle(msg)
                    n.breadcrumb("msg", "\(msg) | in=\(n.peer.ins.map(\.name)) selected=\(n.peer.selected) follows=\(n.peer.follows())")
                    n.apply()
                }
            }
            mesh.gone(peer.id)
        }

        mutating func apply() {
            let c = peer.takeChanges()
            tellPairs(c)
            publish(c.refused)
        }

        func tellPairs(_ c: Links.Changes) {
            if !c.ref && !c.link && !c.moved {
                return
            }
            var m = Pairs.Change(id: peer.id, moved: c.moved)
            m.follows = peer.follows()
            if c.ref {
                m.ref = peer.ref
            }
            if c.link {
                m.linked = true
                m.ins = peer.ins
            }
            switch toPairs.yield(.change(m)) {
            case .enqueued, .terminated:
                break
            case .dropped:
                preconditionFailure("PhiTheta.tellPairs: node \(peer.id) found the Pairs inbox full (\(Links.inboxDepth)) and dropped a change — Go's send blocks there, so Pairs has stopped taking its inbox")
            @unknown default:
                preconditionFailure("PhiTheta.tellPairs: an AsyncStream yield returned a result this code does not know")
            }
        }

        mutating func publish(_ refused: String) {
            peer.snap()
            writeNode()
            if !refused.isEmpty {
                self.refused = refused
            }
        }

        func writeNode() {
            guard let root = persistRoot else { return }
            let nd = peer.node
            do {
                try Store.writeNode(Store.nodePath(Files.nodeDir(root, nd.id)), nd)
            } catch {
                breadcrumb("node-persist", String(describing: error))
            }
        }

        func breadcrumb(_ label: String, _ value: String) {
            PhiTheta.log.debug("\(peer.id, privacy: .public) \(label, privacy: .public): \(value, privacy: .public)")
        }
    }
}
