extension Links {
    public struct Changes: Sendable, Hashable {
        public var moved = false
        public var s = false
        public var ref = false
        public var link = false
        public var refused = ""

        public init() {}
    }

    public struct Seed: Sendable {
        public var frame: Link.Frame
        public var places: [String: Place]
        public var s: Int
        public var refs: [String: Ref]
        public var links: [Link.Link]
        public var selected: [String: String]
        public var tickMs: Int

        public init(frame: Link.Frame, places: [String: Place] = [:], s: Int = 0, refs: [String: Ref] = [:], links: [Link.Link] = [], selected: [String: String] = [:], tickMs: Int = 0) {
            self.frame = frame
            self.places = places
            self.s = s
            self.refs = refs
            self.links = links
            self.selected = selected
            self.tickMs = tickMs
        }
    }

    public struct Peer: Sendable {
        public let id: String
        public internal(set) var s: Int
        public internal(set) var ref: Ref
        public internal(set) var ins: [Link.Link] = []
        public internal(set) var selected = ""
        public internal(set) var node = Node()
        var follow = ""
        public var changed = Changes()

        public init(id: String, seed: Seed) {
            self.id = id
            s = Link.shownS(seed.s)
            ref = seed.refs[id] ?? Ref()
            ref.s = s
            for var l in seed.links where l.to == id {
                if pairFrom(l.from) != nil {
                    preconditionFailure("Links.Peer.init: node \(id) was seeded with \(l.name) twice — there is one pair per sender and receiver, so the scene lists it twice")
                }
                l.setS(s)
                ins.append(l)
            }
            selected = seed.selected[id] ?? ""
            keepSelected()
        }

        public mutating func takeChanges() -> Changes {
            defer { changed = Changes() }
            return changed
        }

        func pairFrom(_ id: String) -> Int? {
            ins.firstIndex { $0.from == id }
        }

        func named(_ name: String) -> Int? {
            ins.firstIndex { $0.name == name }
        }

        mutating func keepSelected() {
            if named(selected) != nil {
                return
            }
            selected = ins.first?.name ?? ""
        }

        public func follows() -> String {
            if let i = named(follow) {
                return ins[i].name
            }
            return ins.first?.name ?? ""
        }

        public mutating func handle(_ msg: Msg) {
            switch msg {
            case .amount(let m): amount(m)
            case .select(let name): choose(name)
            case .setS(let v): setS(v)
            case .setRef(let m): setRef(m)
            case .connect(let from): connect(from)
            case .disconnect(let from): disconnect(from)
            case .setTickMs, .read, .pulse:
                preconditionFailure("Links.Peer.handle: node \(id) was handed a \(msg), which no case takes — every message a node can be sent has a case here, so an unhandled one is a sender naming the wrong thing")
            }
        }

        public mutating func snap() {
            var n = Node(id: id, ref: ref, selected: selected)
            for i in ins.indices {
                if ins[i].delta.s != s {
                    ins[i].setS(s)
                }
                n.in.append(InCell(link: ins[i]))
            }
            node = n
        }
    }
}
