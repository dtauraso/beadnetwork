import Foundation

extension Pairs {
    public enum Msg: Sendable {
        case change(Change)
        case ui(Links.Envelope)
        case read(CheckedContinuation<[Link.Link]?, Never>)
        case places(CheckedContinuation<[String: Links.Place]?, Never>)
    }

    public typealias Inbox = AsyncStream<Msg>

    public struct Handle: Sendable {
        let inbox: Inbox.Continuation

        public func connect(from: String, to: String) {
            send(.ui(Links.Envelope(to: to, msg: .connect(from: from))), "connect")
        }

        public func disconnect(from: String, to: String) {
            send(.ui(Links.Envelope(to: to, msg: .disconnect(from: from))), "disconnect")
        }

        public func read() async -> [Link.Link]? {
            await withCheckedContinuation { c in
                if !send(.read(c), "read") {
                    c.resume(returning: nil)
                }
            }
        }

        public func places() async -> [String: Links.Place]? {
            await withCheckedContinuation { c in
                if !send(.places(c), "places") {
                    c.resume(returning: nil)
                }
            }
        }

        @discardableResult
        func send(_ m: Msg, _ what: String) -> Bool {
            switch inbox.yield(m) {
            case .enqueued:
                return true
            case .terminated:
                return false
            case .dropped:
                preconditionFailure("Pairs.Handle.\(what): the Pairs inbox is full (\(Links.inboxDepth)) and dropped a message — a send that waited would block there, so Pairs has stopped taking its inbox")
            @unknown default:
                preconditionFailure("Pairs.Handle.\(what): an AsyncStream yield returned a result this code does not know")
            }
        }
    }

    public struct Runner: Sendable {
        var state: State
        let inbox: Inbox
        let mesh: Links.Mesh
        let file: URL?
        let sceneCenter: Link.Vec3
        let out: AsyncStream<Drawn>.Continuation

        public struct Made: Sendable {
            public let runner: Runner
            public let handle: Handle
            public let toPairs: Inbox.Continuation
            public let drawn: AsyncStream<Drawn>
        }

        public static func make(seed: Links.Seed, stepRoot: URL?, sceneCenter: Link.Vec3, mesh: Links.Mesh) -> Made {
            let (stream, cont) = Inbox.makeStream(bufferingPolicy: .bufferingOldest(Links.inboxDepth))
            let (drawn, out) = AsyncStream<Drawn>.makeStream(bufferingPolicy: .bufferingNewest(1))
            let r = Runner(state: State(seed: seed), inbox: stream, mesh: mesh, file: stepRoot.map(filePath), sceneCenter: sceneCenter, out: out)
            return Made(runner: r, handle: Handle(inbox: cont), toPairs: cont, drawn: drawn)
        }

        public func run() async {
            var r = self
            r.state.check()
            r.publish()
            r.save()
            for await m in inbox {
                switch m {
                case .change(let c):
                    r.state.take(c)
                    r.publish()
                    r.save()
                case .ui(let e):
                    r.pass(e)
                case .read(let c):
                    c.resume(returning: r.state.pairs)
                case .places(let c):
                    c.resume(returning: r.state.places)
                }
            }
        }

        mutating func pass(_ e: Links.Envelope) {
            if case .connect(let from) = e.msg, state.places[from] == nil {
                state.breadcrumb("pairs-no-place", "\(from)→\(e.to): \(from) has no place, so the pair is not made")
                return
            }
            mesh.send(from: "", e)
        }

        func publish() {
            out.yield(state.drawn(sceneCenter))
        }

        mutating func save() {
            guard let file, !state.places.isEmpty else {
                return
            }
            do {
                try writeFile(file, File(places: state.places, pairs: state.pairs))
            } catch {
                state.breadcrumb("pairs-file-write", String(describing: error))
            }
        }
    }
}
