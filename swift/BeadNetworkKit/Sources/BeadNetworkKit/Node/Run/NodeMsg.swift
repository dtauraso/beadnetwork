import Foundation

public enum NodeRun {
    public static let inboxDepth = 1024

    public enum KindMsg: Sendable {
        case pulse(clock.Pulse)
        case bead(port: String, value: Int)
        case outSteps(handle: String, steps: Int)
    }

    public enum AnimMsg: Sendable {
        case pulse(clock.Pulse)
        case place(handle: String, value: Int)
        case geom(handle: String, BeadAnimation.Placement)
        case clear
    }

    public enum GeomMsg: Sendable {
        case derive
        case drag(target: Vectors.Vec3)
        case neighborMoved(sender: String, delta: polarindex.Offset)
    }

    public static func inbox<M: Sendable>(_ of: M.Type) -> (AsyncStream<M>, AsyncStream<M>.Continuation) {
        AsyncStream.makeStream(of: M.self, bufferingPolicy: .bufferingOldest(inboxDepth))
    }

    public static func send<M: Sendable>(_ to: AsyncStream<M>.Continuation, _ m: M, _ site: String) {
        switch to.yield(m) {
        case .enqueued, .terminated:
            break
        case .dropped:
            preconditionFailure("\(site): an inbox is full (\(inboxDepth)) and dropped a message — a task takes its inbox every pulse, so a full one means that task has stopped running, not that messages came too fast")
        @unknown default:
            preconditionFailure("\(site): an AsyncStream yield returned a result this code does not know")
        }
    }
}
