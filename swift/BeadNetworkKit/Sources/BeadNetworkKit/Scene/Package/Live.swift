import Foundation
import Observation

extension Package {
    public enum Edit: Sendable {
        case placeNode(Links.Node)
        case places([String: Links.Place])
        case kindNode(id: String, index: polarindex.Index, offsets: [String: polarindex.Offset])
    }

    public struct Edits: Sendable {
        let run: Int
        let inbox: AsyncStream<(Int, Edit)>.Continuation

        public func send(_ e: Edit) {
            inbox.yield((run, e))
        }
    }

    @MainActor
    @Observable
    public final class Live {
        public let url: URL
        public private(set) var doc: Doc
        @ObservationIgnored let saver: Saver
        @ObservationIgnored let inbox: AsyncStream<(Int, Edit)>.Continuation
        @ObservationIgnored var runs: [Int: Int] = [:]
        @ObservationIgnored var lastRun = 0

        public init(url: URL, doc: Doc) {
            self.url = url
            self.doc = doc
            saver = Saver(url)
            let (edits, inbox) = AsyncStream<(Int, Edit)>.makeStream(bufferingPolicy: .unbounded)
            self.inbox = inbox
            Task { @MainActor [weak self] in
                for await (run, e) in edits {
                    self?.take(run, e)
                }
            }
        }

        public static func open(_ url: URL) throws -> Live {
            Live(url: url, doc: try read(url))
        }

        deinit {
            inbox.finish()
            saver.finish()
        }

        public func edit(_ change: (inout Doc) -> Void) {
            let was = doc
            change(&doc)
            if doc != was {
                saver.send(doc)
            }
        }

        public func begin(top: Int) -> Edits {
            lastRun += 1
            runs[lastRun] = top
            return Edits(run: lastRun, inbox: inbox)
        }

        public func renumberTops(_ map: (Int) -> Int?) {
            runs = runs.compactMapValues { $0 == 0 ? 0 : map($0) }
        }

        func take(_ run: Int, _ e: Edit) {
            guard let top = runs[run] else {
                return
            }
            edit { d in
                d.editNodes(top) { nodes in Package.apply(&nodes, e) }
            }
        }
    }

    static func apply(_ nodes: inout [String: Node], _ e: Edit) {
        switch e {
        case .placeNode(let n):
            guard var node = nodes[n.id] else { return }
            node.file.ref = Ref(phi: n.ref.phi, theta: n.ref.theta, s: n.ref.s)
            node.links = [:]
            node.file.selected = nil
            for c in n.in {
                let l = c.link
                node.links[l.from] = InFile(phi: l.delta.phi, theta: l.delta.theta, r: l.delta.r, s: l.delta.s)
                if l.name == n.selected {
                    node.file.selected = l.from
                }
            }
            nodes[n.id] = node
        case .places(let places):
            for (id, p) in places where nodes[id] != nil {
                nodes[id]?.file.at = At(phi: p.phi, theta: p.theta, r: p.r)
            }
        case .kindNode(let id, let index, let offsets):
            guard nodes[id] != nil else { return }
            nodes[id]?.file.index = Index(phi: index.phi, theta: index.theta, r: index.r)
            for (label, o) in offsets where nodes[id]?.edges[label] != nil {
                nodes[id]?.edges[label]?.offset = Index(phi: o.phi, theta: o.theta, r: o.r)
            }
        }
    }
}
