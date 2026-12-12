import Foundation

extension Topology {
    public struct KindData: Sendable, Hashable {
        public var initList: [Int] = []
        public var repeats = false
        public var held: Int?
    }

    public struct KindNode: Sendable, Hashable {
        public var id: String
        public var type: String
        public var base: polarindex.Index
        public var drag: polarindex.Offset
        public var edges: [EdgeTable.Edge]
        public var data: KindData
    }
}
