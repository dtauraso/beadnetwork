import Foundation
import Observation

extension Package {
    public enum Edit: Sendable {
        case pair(Link.Link)
        case unpair(from: String, to: String)
        case at(String, Links.Place)
        case ref(String, Links.Ref)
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
        case .pair(let l):
            nodes[l.to]?.links[l.from] = InFile(phi: l.delta.phi, theta: l.delta.theta, r: l.delta.r, s: l.delta.s)
        case .unpair(let from, let to):
            nodes[to]?.links[from] = nil
            if nodes[to]?.file.selected == from {
                nodes[to]?.file.selected = nil
            }
        case .at(let id, let p):
            nodes[id]?.file.at = At(phi: p.phi, theta: p.theta, r: p.r)
        case .ref(let id, let r):
            nodes[id]?.file.ref = Ref(phi: r.phi, theta: r.theta, s: r.s)
        case .kindNode(let id, let index, let offsets):
            guard nodes[id] != nil else { return }
            nodes[id]?.file.index = Index(phi: index.phi, theta: index.theta, r: index.r)
            for (label, o) in offsets where nodes[id]?.edges[label] != nil {
                nodes[id]?.edges[label]?.offset = Index(phi: o.phi, theta: o.theta, r: o.r)
            }
        }
    }
}
