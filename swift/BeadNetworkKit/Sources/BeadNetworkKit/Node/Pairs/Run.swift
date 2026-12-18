import Foundation
import os

extension Pairs {
    static let inboxDepth = 1024
    static let log = Trace.log("Pairs")

    public enum Msg: Sendable {
        case amount(Axis.Ints)
        case setRef(id: String, Links.SetRef)
        case setS(Int)
        case aMoved(Links.Place)
        case feeds([Handle])
        case read(CheckedContinuation<Read?, Never>)
    }

    public struct Read: Sendable {
        public var pair: Pair
        public var refused: String
    }

    public struct Handle: Sendable {
        public let from: String
        public let to: String
        let inbox: AsyncStream<Msg>.Continuation

        public var name: String { from + "→" + to }

        @discardableResult
        func send(_ m: Msg) -> Bool {
            switch inbox.yield(m) {
            case .enqueued:
                return true
            case .terminated:
                return false
            case .dropped:
                preconditionFailure("Pairs.Handle.send: pair \(name)'s inbox is full (\(Pairs.inboxDepth)) and dropped \(m) — a send that waited would block there, so that pair's task has stopped taking its inbox")
            @unknown default:
                preconditionFailure("Pairs.Handle.send: an AsyncStream yield returned a result this code does not know")
            }
        }

        func read() async -> Read? {
            await withCheckedContinuation { c in
                if !send(.read(c)) {
                    c.resume(returning: nil)
                }
            }
        }

        func stop() { inbox.finish() }
    }

    struct Runner: Sendable {
        var pair: Pair
        let inbox: AsyncStream<Msg>
        let edits: Package.Edits?
        let sceneCenter: Link.Vec3
        let out: AsyncStream<Part>.Continuation
        var feeds: [Handle] = []
        var refused = ""

        static func make(_ pair: Pair, edits: Package.Edits?, sceneCenter: Link.Vec3, out: AsyncStream<Part>.Continuation) -> (Runner, Handle) {
            let (stream, cont) = AsyncStream<Msg>.makeStream(bufferingPolicy: .bufferingOldest(Pairs.inboxDepth))
            let r = Runner(pair: pair, inbox: stream, edits: edits, sceneCenter: sceneCenter, out: out)
            return (r, Handle(from: pair.a.id, to: pair.b.id, inbox: cont))
        }

        func run() async {
            var r = self
            r.publish()
            for await m in inbox {
                r.take(m)
            }
            out.yield(Part(key: pair.name, nodes: [], arrows: []))
        }

        mutating func take(_ m: Msg) {
            switch m {
            case .amount(let d):
                refused = pair.amount(d)
                if refused.isEmpty {
                    save(.pair(pair.link))
                    movedB()
                }
            case .setRef(let id, let m):
                let moved = pair.setRef(id, m)
                save(.ref(id, id == pair.a.id ? pair.a.ref : pair.b.ref))
                if moved {
                    movedB()
                }
            case .setS(let v):
                pair.setS(v)
                save(.pair(pair.link))
                save(.ref(pair.a.id, pair.a.ref))
                save(.ref(pair.b.id, pair.b.ref))
            case .aMoved(let place):
                pair.aMoved(place)
            case .feeds(let hs):
                feeds = hs
                return
            case .read(let c):
                c.resume(returning: Read(pair: pair, refused: refused))
                refused = ""
                return
            }
            let name = pair.name, b = pair.b.place, what = String(describing: m)
            Pairs.log.debug("\(name, privacy: .public) \(what, privacy: .public): b at \(b.phi) \(b.theta) \(b.r)")
            publish()
        }

        func movedB() {
            save(.at(pair.b.id, pair.b.place))
            for h in feeds {
                h.send(.aMoved(pair.b.place))
            }
        }

        func save(_ e: Package.Edit) {
            edits?.send(e)
        }

        func publish() {
            out.yield(pair.part(sceneCenter))
        }
    }
}
