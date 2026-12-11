import Foundation

public enum Block {
    public typealias Vec3 = Vectors.Vec3

    public struct NodeShown: Sendable, Hashable {
        public var kind: String
        public var center: Vec3
        public var radius: Double
    }

    public enum Value: Sendable {
        case node(id: String, NodeShown)
        case edges(id: String, [Vectors.Segment])
        case beads(id: String, [BeadAnimation.Shown])
        case interior(id: String, [Interior.Slot])
    }

    public typealias Inbox = AsyncStream<Value>

    @MainActor
    public final class Latest {
        public private(set) var nodes: [String: NodeShown] = [:]
        public private(set) var edges: [String: [Vectors.Segment]] = [:]
        public private(set) var beads: [String: [BeadAnimation.Shown]] = [:]
        public private(set) var interior: [String: [Interior.Slot]] = [:]
        public private(set) var nodesVersion = 0
        public private(set) var beadsVersion = 0

        public init() {}

        public func take(_ v: Value) {
            switch v {
            case .node(let id, let n):
                nodes[id] = n
                nodesVersion += 1
            case .edges(let id, let e):
                edges[id] = e
                nodesVersion += 1
            case .beads(let id, let b):
                beads[id] = b
                beadsVersion += 1
            case .interior(let id, let h):
                interior[id] = h
                nodesVersion += 1
            }
        }
    }
}
