extension Links {
    public struct InCell: Sendable, Hashable {
        public var link: Link.Link

        public init(link: Link.Link) {
            self.link = link
        }
    }

    public struct Node: Sendable, Hashable {
        public var id: String
        public var ref: Ref
        public var `in`: [InCell]
        public var selected: String

        public init(id: String = "", ref: Ref = Ref(), in: [InCell] = [], selected: String = "") {
            self.id = id
            self.ref = ref
            self.in = `in`
            self.selected = selected
        }

        public func links() -> [Link.Link] {
            self.in.map(\.link)
        }

        public func inFrom(_ from: String) -> InCell? {
            self.in.first { $0.link.from == from }
        }
    }

    public struct State: Sendable, Hashable {
        public var node: Node
        public var refused: String

        public init(node: Node = Node(), refused: String = "") {
            self.node = node
            self.refused = refused
        }
    }
}
