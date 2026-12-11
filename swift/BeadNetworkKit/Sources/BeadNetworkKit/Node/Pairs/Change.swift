public enum Pairs {
    public struct Change: Sendable, Hashable {
        public var id: String
        public var ref: Links.Ref?
        public var ins: [Link.Link]
        public var linked: Bool
        public var follows: String
        public var moved: Bool

        public init(id: String, ref: Links.Ref? = nil, ins: [Link.Link] = [], linked: Bool = false, follows: String = "", moved: Bool = false) {
            self.id = id
            self.ref = ref
            self.ins = ins
            self.linked = linked
            self.follows = follows
            self.moved = moved
        }
    }

    public enum Msg: Sendable {
        case change(Change)
    }

    public typealias Inbox = AsyncStream<Msg>
}
