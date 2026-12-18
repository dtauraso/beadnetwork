import Foundation

extension Pairs.Net {
    public func connect(from: String, to: String) async {
        if from == to || handles[from + "→" + to] != nil {
            return
        }
        if let into = handles.values.first(where: { $0.to == to }) {
            refused = "\(from)→\(to): \(to) already has \(into.name) into it, and a node takes one pair in, so \(from)→\(to) is not made"
            return
        }
        guard let a = await end(from), let b = await end(to) else {
            refused = "\(from)→\(to): one of the two has no place, so the pair is not made"
            return
        }
        var l = Link.Link(from: from, to: to)
        l.setS(s)
        start(Pairs.Pair(frame: frame, link: l, a: a, b: b))
        edits?.send(.pair(l))
        out.yield(Pairs.Part(key: "node " + from, nodes: [], arrows: []))
        out.yield(Pairs.Part(key: "node " + to, nodes: [], arrows: []))
        refeed()
    }

    public func disconnect(from: String, to: String) async {
        let name = from + "→" + to
        guard let h = handles[name] else {
            return
        }
        let last = await h.read()
        handles[name] = nil
        h.stop()
        edits?.send(.unpair(from: from, to: to))
        if let p = last?.pair {
            for e in [p.a, p.b] where !touches(e.id) {
                still[e.id] = e
                showStill(e.id)
            }
        }
        refeed()
    }

    func end(_ id: String) async -> Pairs.End? {
        if let h = handles.values.first(where: { $0.to == id }), let r = await h.read() {
            return r.pair.b
        }
        if let h = handles.values.first(where: { $0.from == id }), let r = await h.read() {
            return r.pair.a
        }
        return still[id]
    }
}
