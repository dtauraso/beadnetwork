import Foundation
import os

extension Pairs {
    static let inboxDepth = 1024
    static let log = Trace.log("Pairs")

    public enum Msg: Sendable {
        case amount(Axis.Ints)
        case setS(Int)
        case followers([Package.LinkRef])
        case hold(URL)
        case remove
    }

    public struct Counts: Sendable {
        public var name: String
        public var delta: Link.Sum
        public var refused = ""
    }

    public struct Handle: Sendable {
        public let from: String
        public let to: String
        let inbox: AsyncStream<Msg>.Continuation
        public let out: AsyncStream<Counts>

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

        public func stop() { inbox.finish() }
    }

    static func start(_ pair: Pair, at url: URL, after was: Task<Void, Never>?) -> (Handle, Task<Void, Never>) {
        let (inbox, cont) = AsyncStream<Msg>.makeStream(bufferingPolicy: .bufferingOldest(Pairs.inboxDepth))
        let (out, outCont) = AsyncStream<Counts>.makeStream(bufferingPolicy: .bufferingNewest(1))
        let r = Runner(pair: pair, inbox: inbox, out: outCont, url: url)
        return (Handle(from: pair.link.from, to: pair.link.to, inbox: cont, out: out), Task {
            await was?.value
            await r.run()
        })
    }

    struct Runner: Sendable {
        var pair: Pair
        let inbox: AsyncStream<Msg>
        let out: AsyncStream<Counts>.Continuation
        var url: URL
        var saver = Package.Saver()

        var counts: Counts { Counts(name: pair.name, delta: pair.link.delta) }

        func run() async {
            var r = self
            out.yield(counts)
            for await m in inbox {
                await r.take(m)
            }
            out.finish()
            await r.saver.finish()
        }

        func save() { saver.send([url: pair.link.file]) }

        func removeFile() async {
            await saver.finish()
            do {
                try Package.remove(url)
            } catch {
                Package.log.fault("\(url.path, privacy: .public): \(String(describing: error), privacy: .public)")
            }
        }

        mutating func take(_ m: Msg) async {
            switch m {
            case .amount(let d):
                var c = counts
                c.refused = pair.amount(d)
                if c.refused.isEmpty {
                    save()
                    await pair.apply()
                    c = counts
                }
                out.yield(c)
            case .setS(let v):
                pair.link.setS(v)
                save()
                out.yield(counts)
            case .followers(let f):
                pair.link.followers = f
                save()
            case .hold(let to):
                await removeFile()
                url = to
                saver = Package.Saver()
                save()
            case .remove:
                await removeFile()
            }
            let name = pair.name, what = String(describing: m)
            Pairs.log.debug("\(name, privacy: .public) \(what, privacy: .public)")
        }
    }
}
