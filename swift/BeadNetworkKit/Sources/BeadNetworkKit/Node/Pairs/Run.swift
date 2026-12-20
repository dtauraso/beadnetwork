import Foundation
import os

extension Pairs {
    static let inboxDepth = 1024
    static let log = Trace.log("Pairs")

    public enum Msg: Sendable {
        case amount(Axis.Ints)
        case setRef(Links.SetRef)
        case setS(Int)
        case read(CheckedContinuation<Read?, Never>)
        case chain(Handle)
        case from(Links.PolarCounts, round: String)
    }

    public struct Read: Sendable {
        public var pair: Pair
        public var refused: String
    }

    public struct Handle: Sendable {
        public let from: String
        public let to: String
        public let upstream: String?
        let inbox: AsyncStream<Msg>.Continuation
        public let out: AsyncStream<Part>

        public var name: String { from + "→" + to }

        @discardableResult
        public func send(_ m: Msg) -> Bool {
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

        public func read() async -> Read? {
            await withCheckedContinuation { c in
                if !send(.read(c)) {
                    c.resume(returning: nil)
                }
            }
        }

        public func stop() { inbox.finish() }
    }

    public static func start(_ pair: Pair, edits: Package.Edits?, sceneCenter: Link.Vec3) -> (Handle, Task<Void, Never>) {
        let (inbox, cont) = AsyncStream<Msg>.makeStream(bufferingPolicy: .bufferingOldest(Pairs.inboxDepth))
        let (parts, out) = AsyncStream<Part>.makeStream(bufferingPolicy: .bufferingNewest(1))
        let r = Runner(pair: pair, inbox: inbox, edits: edits, sceneCenter: sceneCenter, out: out)
        return (Handle(from: pair.a.id, to: pair.b.id, upstream: pair.link.upstream, inbox: cont, out: parts), Task { await r.run() })
    }

    struct Runner: Sendable {
        var pair: Pair
        let inbox: AsyncStream<Msg>
        let edits: Package.Edits?
        let sceneCenter: Link.Vec3
        let out: AsyncStream<Part>.Continuation
        var refused = ""
        var chained: [Handle] = []

        func run() async {
            var r = self
            r.publish()
            for await m in inbox {
                r.take(m)
            }
            out.finish()
        }

        mutating func take(_ m: Msg) {
            switch m {
            case .amount(let d):
                refused = pair.amount(d)
                if refused.isEmpty {
                    save(.pair(pair.link))
                    save(.at(pair.b.id, pair.b.polar))
                    yieldB(pair.name)
                }
            case .setRef(let m):
                pair.setRef(m)
                save(.ref(pair.a.id, pair.a.ref))
                save(.at(pair.b.id, pair.b.polar))
                yieldB(pair.name)
            case .setS(let v):
                pair.setS(v)
                save(.pair(pair.link))
                save(.ref(pair.a.id, pair.a.ref))
            case .read(let c):
                c.resume(returning: Read(pair: pair, refused: refused))
                refused = ""
                return
            case .chain(let h):
                chained.removeAll { $0.name == h.name }
                chained.append(h)
                return
            case .from(let p, let round):
                if round == pair.name {
                    return
                }
                if chained.contains(where: { $0.name == round }) {
                    refused = pair.reach(from: p)
                    save(.pair(pair.link))
                    save(.ref(pair.a.id, pair.a.ref))
                    publish()
                    return
                }
                pair.from(p)
                save(.at(pair.b.id, pair.b.polar))
                yieldB(round)
            }
            let name = pair.name, b = pair.b.polar, what = String(describing: m)
            Pairs.log.debug("\(name, privacy: .public) \(what, privacy: .public): b at \(b.phi) \(b.theta) \(b.r)")
            publish()
        }

        mutating func yieldB(_ round: String) {
            let b = pair.b.polar
            chained = chained.filter { $0.send(.from(b, round: round)) }
        }

        func save(_ e: Package.Edit) {
            edits?.send(e)
        }

        func publish() {
            out.yield(pair.part(sceneCenter))
        }
    }
}
