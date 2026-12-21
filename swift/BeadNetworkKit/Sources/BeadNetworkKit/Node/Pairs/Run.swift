import Foundation
import os

extension Pairs {
    static let inboxDepth = 1024
    static let log = Trace.log("Pairs")

    public enum Msg: Sendable {
        case amount(Axis.Ints)
        case setS(Int)
        case apply
        case read(CheckedContinuation<Read?, Never>)
    }

    public struct Read: Sendable {
        public var link: Link.Link
        public var refused: String
    }

    public struct Handle: Sendable {
        public let from: String
        public let to: String
        public let upstream: String?
        let inbox: AsyncStream<Msg>.Continuation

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

    public static func start(_ pair: Pair, edits: Package.Edits?) -> (Handle, Task<Void, Never>) {
        let (inbox, cont) = AsyncStream<Msg>.makeStream(bufferingPolicy: .bufferingOldest(Pairs.inboxDepth))
        let r = Runner(pair: pair, inbox: inbox, edits: edits)
        return (Handle(from: pair.link.from, to: pair.link.to, upstream: pair.link.upstream, inbox: cont), Task { await r.run() })
    }

    struct Runner: Sendable {
        var pair: Pair
        let inbox: AsyncStream<Msg>
        let edits: Package.Edits?
        var refused = ""

        func run() async {
            var r = self
            for await m in inbox {
                await r.take(m)
            }
        }

        mutating func take(_ m: Msg) async {
            switch m {
            case .amount(let d):
                refused = pair.amount(d)
                if refused.isEmpty {
                    edits?.send(.pair(pair.link))
                    await pair.apply(edits)
                }
            case .setS(let v):
                pair.link.setS(v)
                edits?.send(.pair(pair.link))
            case .apply:
                await pair.apply(edits)
            case .read(let c):
                c.resume(returning: Read(link: pair.link, refused: refused))
                refused = ""
                return
            }
            let name = pair.name, what = String(describing: m)
            Pairs.log.debug("\(name, privacy: .public) \(what, privacy: .public)")
        }
    }
}
