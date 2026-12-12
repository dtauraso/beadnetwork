import Foundation
import os

public enum PhiTheta {
    public struct BuildError: Error, CustomStringConvertible {
        public let description: String
    }

    static let log = Trace.log("PhiTheta")

    public struct Node: Sendable {
        let inbox: Links.Inbox
        let mesh: Links.Mesh
        let toPairs: Pairs.Inbox.Continuation
        var peer: Links.Peer
        var refused = ""
        var tickMs: Int
        let edits: Package.Edits?

        public init(id: String, seed: Links.Seed, inbox: Links.Inbox, mesh: Links.Mesh, toPairs: Pairs.Inbox.Continuation, edits: Package.Edits? = nil) throws {
            if seed.places[id] == nil {
                throw BuildError(description: "PhiTheta: node \"\(id)\" has no `at` place in its node.json — a links node is placed on the scene sphere by its own place, and has nowhere to stand without one")
            }
            self.inbox = inbox
            self.mesh = mesh
            self.toPairs = toPairs
            self.edits = edits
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
                preconditionFailure("PhiTheta.tellPairs: node \(peer.id) found the Pairs inbox full (\(Links.inboxDepth)) and dropped a change — a send that waited would block there, so Pairs has stopped taking its inbox")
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
            edits?.send(.placeNode(peer.node))
        }

        func breadcrumb(_ label: String, _ value: String) {
            PhiTheta.log.debug("\(peer.id, privacy: .public) \(label, privacy: .public): \(value, privacy: .public)")
        }
    }
}
