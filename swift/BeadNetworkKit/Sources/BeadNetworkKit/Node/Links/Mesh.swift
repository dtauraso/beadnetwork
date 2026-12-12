extension Links {
    public static let inboxDepth = 1024

    public typealias Inbox = AsyncStream<Msg>

    public struct Mesh: Sendable {
        var inboxes: [String: Inbox.Continuation] = [:]
        public private(set) var ids: [String] = []

        public init() {}

        public mutating func claim(_ id: String) -> Inbox {
            if inboxes[id] != nil {
                preconditionFailure("Links.Mesh.claim: node \(id) claimed its links inbox twice — each node owns exactly one, made when the scene builds it")
            }
            let (stream, inbox) = Inbox.makeStream(bufferingPolicy: .bufferingOldest(inboxDepth))
            inboxes[id] = inbox
            ids.append(id)
            return stream
        }

        public func has(_ id: String) -> Bool { inboxes[id] != nil }

        public func inbox(_ id: String) -> Inbox.Continuation? { inboxes[id] }

        public func gone(_ id: String) { inboxes[id]?.finish() }

        public func send(from: String, _ e: Envelope) {
            if e.to != all {
                deliver(e.to, e.msg)
                return
            }
            for id in ids where id != from {
                deliver(id, e.msg)
            }
        }

        public func read(_ id: String) async -> State? {
            guard let inbox = inboxes[id] else {
                return nil
            }
            return await withCheckedContinuation { c in
                switch inbox.yield(.read(c)) {
                case .enqueued:
                    break
                case .terminated:
                    c.resume(returning: nil)
                case .dropped:
                    preconditionFailure("Links.Mesh.read: node \(id)'s links inbox is full (\(inboxDepth)) and dropped a read — a send that waited would block there, so the node has stopped taking its inbox")
                @unknown default:
                    preconditionFailure("Links.Mesh.read: an AsyncStream yield returned a result this code does not know")
                }
            }
        }

        func deliver(_ to: String, _ msg: Msg) {
            guard let inbox = inboxes[to] else {
                return
            }
            switch inbox.yield(msg) {
            case .enqueued, .terminated:
                break
            case .dropped:
                preconditionFailure("Links.Mesh.deliver: node \(to)'s links inbox is full (\(inboxDepth)) and dropped a message — a send that waited would block there, so the node has stopped taking its inbox")
            @unknown default:
                preconditionFailure("Links.Mesh.deliver: an AsyncStream yield returned a result this code does not know")
            }
        }
    }
}
