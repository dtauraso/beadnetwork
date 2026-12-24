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
        case read(CheckedContinuation<Read?, Never>)
    }

    public struct Read: Sendable {
        public var link: Link.Link
        public var refused: String
    }

    public struct Handle: Sendable {
        public let from: String
        public let to: String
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

    static func start(_ pair: Pair, at url: URL, after was: Task<Void, Never>?) -> (Handle, Task<Void, Never>) {
        let (inbox, cont) = AsyncStream<Msg>.makeStream(bufferingPolicy: .bufferingOldest(Pairs.inboxDepth))
        let r = Runner(pair: pair, inbox: inbox, url: url)
        return (Handle(from: pair.link.from, to: pair.link.to, inbox: cont), Task {
            await was?.value
            await r.run()
        })
    }

    struct Runner: Sendable {
        var pair: Pair
        let inbox: AsyncStream<Msg>
        var url: URL
        var saver = Package.Saver()
        var refused = ""

        func run() async {
            var r = self
            for await m in inbox {
                await r.take(m)
            }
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
                refused = pair.amount(d)
                if refused.isEmpty {
                    save()
                    await pair.apply()
                }
            case .setS(let v):
                pair.link.setS(v)
                save()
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
