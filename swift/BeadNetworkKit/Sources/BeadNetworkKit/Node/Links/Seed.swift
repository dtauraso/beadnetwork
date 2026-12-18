extension Links {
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
}
