import Foundation
import os

public enum Places {
    static let inboxDepth = 1024
    static let log = Trace.log("Places")

    public struct Place: Sendable, Hashable {
        public var id: String
        public var polar: Links.PolarCounts
        public var ref: Links.Ref
    }

    public enum Msg: Sendable {
        case read(CheckedContinuation<Place?, Never>)
        case toward(Link.Vec3, Package.Edits?)
        case setRef(Links.SetRef, Package.Edits?)
        case setS(Int, Package.Edits?)
    }

    public struct Handle: Sendable {
        public let id: String
        let inbox: AsyncStream<Msg>.Continuation
        public let out: AsyncStream<Place>

        @discardableResult
        public func send(_ m: Msg) -> Bool {
            switch inbox.yield(m) {
            case .enqueued:
                return true
            case .terminated:
                return false
            case .dropped:
                preconditionFailure("Places.Handle.send: node \(id)'s inbox is full (\(Places.inboxDepth)) and dropped \(m) — a send that waited would block there, so that node's task has stopped taking its inbox")
            @unknown default:
                preconditionFailure("Places.Handle.send: an AsyncStream yield returned a result this code does not know")
            }
        }

        public func read() async -> Place? {
            await withCheckedContinuation { c in
                if !send(.read(c)) {
                    c.resume(returning: nil)
                }
            }
        }

        public func stop() { inbox.finish() }
    }

    public static func start(_ place: Place, frame: Link.Frame) -> (Handle, Task<Void, Never>) {
        let (inbox, cont) = AsyncStream<Msg>.makeStream(bufferingPolicy: .bufferingOldest(Places.inboxDepth))
        let (out, outCont) = AsyncStream<Place>.makeStream(bufferingPolicy: .bufferingNewest(1))
        let r = Runner(place: place, frame: frame, inbox: inbox, out: outCont)
        return (Handle(id: place.id, inbox: cont, out: out), Task { await r.run() })
    }

    struct Runner: Sendable {
        var place: Place
        let frame: Link.Frame
        let inbox: AsyncStream<Msg>
        let out: AsyncStream<Place>.Continuation

        func run() async {
            var r = self
            out.yield(place)
            for await m in inbox {
                r.take(m)
            }
            out.finish()
        }

        mutating func take(_ m: Msg) {
            switch m {
            case .read(let c):
                c.resume(returning: place)
                return
            case .toward(let p, let edits):
                place.polar = frame.gridNear(p, place.polar)
                edits?.send(.at(place.id, place.polar))
            case .setRef(let m, let edits):
                place.ref.set(m)
                edits?.send(.ref(place.id, place.ref))
            case .setS(let v, let edits):
                place.ref.rescale(v)
                edits?.send(.ref(place.id, place.ref))
            }
            let id = place.id, p = place.polar, what = String(describing: m)
            Places.log.debug("\(id, privacy: .public) \(what, privacy: .public): at \(p.phi) \(p.theta) \(p.r)")
            out.yield(place)
        }
    }
}
