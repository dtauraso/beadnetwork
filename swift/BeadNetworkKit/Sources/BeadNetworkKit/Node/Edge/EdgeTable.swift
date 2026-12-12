import Foundation

public enum EdgeTable {
    public struct Edge: Sendable, Hashable {
        public var label: String
        public var source: String
        public var handle: String
        public var target: String
        public var targetPort: String
        public var base: polarindex.Offset
        public var drag: polarindex.Offset

        public var delta: polarindex.Offset { polarindex.sum(base, drag) }
    }
}
