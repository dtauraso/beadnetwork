import Foundation

extension Pairs {
    public struct Seen: Sendable {
        public var links: [Link.Link] = []
        public var places: [String: Links.Place] = [:]
        public var refs: [String: Links.Ref] = [:]
        public var refused = ""
    }

    @MainActor
    public final class Net {
        public let frame: Link.Frame
        public let sceneCenter: Link.Vec3
        public let parts: AsyncStream<Part>
        let out: AsyncStream<Part>.Continuation
        let edits: Package.Edits?
        var s: Int
        var handles: [String: Handle] = [:]
        var still: [String: End] = [:]
        var refused = ""
        public private(set) var tasks: [Task<Void, Never>] = []

        public init(seed: Links.Seed, ids: [String], edits: Package.Edits?, sceneCenter: Link.Vec3) {
            frame = seed.frame
            self.sceneCenter = sceneCenter
            self.edits = edits
            s = Link.shownS(seed.s)
            (parts, out) = AsyncStream<Part>.makeStream(bufferingPolicy: .unbounded)
            for id in ids {
                var ref = seed.refs[id] ?? Links.Ref()
                ref.s = s
                still[id] = End(id: id, place: seed.places[id] ?? Links.Place(), ref: ref)
            }
            for l in seed.links {
                guard let a = still[l.from], let b = still[l.to] else {
                    continue
                }
                start(Pair(frame: frame, link: Link.normalized(l, s), a: a, b: b))
            }
            for id in ids where !touches(id) {
                showStill(id)
            }
            refeed()
        }

        func touches(_ id: String) -> Bool {
            handles.values.contains { $0.from == id || $0.to == id }
        }

        func start(_ p: Pair) {
            let (r, h) = Runner.make(p, edits: edits, sceneCenter: sceneCenter, out: out)
            handles[h.name] = h
            tasks.append(Task { await r.run() })
        }

        func refeed() {
            for h in handles.values {
                h.send(.feeds(handles.values.filter { $0.from == h.to }))
            }
        }

        func showStill(_ id: String) {
            let nodes = still[id].map { [Pairs.drawn($0, frame, sceneCenter)] } ?? []
            out.yield(Part(key: "node " + id, nodes: nodes, arrows: []))
        }

        public func amount(_ pair: String, _ d: Axis.Ints) {
            handles[pair]?.send(.amount(d))
        }

        public func setRef(_ id: String, _ m: Links.SetRef) {
            let hs = handles.values.filter { $0.from == id || $0.to == id }
            for h in hs {
                h.send(.setRef(id: id, m))
            }
            guard hs.isEmpty, var e = still[id] else {
                return
            }
            e.ref.set(m)
            still[id] = e
            edits?.send(.ref(id, e.ref))
            showStill(id)
        }

        public func setS(_ v: Int) {
            s = v
            for h in handles.values {
                h.send(.setS(v))
            }
            for id in still.keys where !touches(id) {
                still[id]?.ref.s = v
                if let e = still[id] {
                    edits?.send(.ref(id, e.ref))
                }
                showStill(id)
            }
        }

        public func read() async -> Seen {
            var seen = Seen()
            var asB: [String: End] = [:]
            var asA: [String: End] = [:]
            for h in handles.values.sorted(by: { byBytes($0.name, $1.name) }) {
                guard let r = await h.read() else {
                    continue
                }
                seen.links.append(r.pair.link)
                asA[r.pair.a.id] = r.pair.a
                asB[r.pair.b.id] = r.pair.b
                if seen.refused.isEmpty {
                    seen.refused = r.refused
                }
            }
            for (id, e) in still.merging(asA, uniquingKeysWith: { $1 }).merging(asB, uniquingKeysWith: { $1 }) {
                seen.places[id] = e.place
                seen.refs[id] = e.ref
            }
            if !refused.isEmpty {
                seen.refused = refused
                refused = ""
            }
            return seen
        }
    }
}
