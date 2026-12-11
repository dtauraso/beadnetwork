import Foundation

extension BeadAnimation {
    public struct Ports: Sendable {
        var queues: [String: [Int]] = [:]
        var steps: [String: Int] = [:]
        let handles: [String: [String]]
        let toAnim: AsyncStream<NodeRun.AnimMsg>.Continuation
        let publish: Block.Inbox.Continuation
        let id: String

        init(id: String, handles: [String: [String]], toAnim: AsyncStream<NodeRun.AnimMsg>.Continuation, publish: Block.Inbox.Continuation) {
            self.id = id
            self.handles = handles
            self.toAnim = toAnim
            self.publish = publish
        }

        public func wired(_ port: String) -> Bool {
            !(handles[port] ?? []).isEmpty
        }

        public mutating func recv(_ port: String) -> Int? {
            guard var q = queues[port], !q.isEmpty else {
                return nil
            }
            let v = q.removeFirst()
            queues[port] = q
            return v
        }

        public func steps(_ port: String) -> Int {
            handles[port]?.first.flatMap { steps[$0] } ?? 0
        }

        public func allSteps(_ port: String) -> [Int] {
            (handles[port] ?? []).map { steps[$0] ?? 0 }
        }

        @discardableResult
        public func place(_ port: String, _ value: Int) -> Int {
            let hs = handles[port] ?? []
            if !hs.isEmpty {
                Trace.log(Trace.node(id)).debug("fire \(port, privacy: .public) \(value)")
            }
            for h in hs {
                Trace.log(Trace.node(id)).debug("send \(h, privacy: .public) \(value)")
                NodeRun.send(toAnim, .place(handle: h, value: value), "BeadAnimation.Ports.place")
            }
            return hs.count
        }

        public func show(_ slots: [Interior.Slot]) {
            NodeRun.send(publish, .interior(id: id, slots), "BeadAnimation.Ports.show")
        }

        mutating func take(_ port: String, _ value: Int) {
            queues[port, default: []].append(value)
        }
    }
}
