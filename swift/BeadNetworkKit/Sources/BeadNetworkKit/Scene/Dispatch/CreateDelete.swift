import Foundation

enum Dispatch {
    static let kindPhiTheta = "PhiTheta"

    static func newNodeID(_ nodes: [String: Package.Node]) -> String {
        String((nodes.keys.compactMap { Int($0) }.max() ?? 0) + 1)
    }

    static func refuseStructural(_ scene: URL, kind: String?) -> String? {
        let s = Scenes.scene(for: scene)
        if !s.editable { return "this scene does not take structural edits" }
        if let kind, !s.kinds.isEmpty, !s.kinds.contains(kind) { return "this scene does not take \(kind) nodes" }
        return nil
    }

    @MainActor
    static func addLinkNode(_ live: Package.Live, top: Int, at: Links.PolarCounts) -> String? {
        if let why = refuseStructural(live.url, kind: kindPhiTheta) { return why }
        live.edit { d in
            d.editNodes(top) { nodes in
                var n = Package.Node()
                n.file.kind = kindPhiTheta
                n.file.at = Package.At(phi: at.phi, theta: at.theta, r: at.r)
                nodes[newNodeID(nodes)] = n
            }
        }
        return nil
    }

    @MainActor
    static func addChainNode(_ live: Package.Live, top: Int, at: Links.PolarCounts, linkAt: [Int], link: Link.Link, after u: String) -> String? {
        if let why = refuseStructural(live.url, kind: kindPhiTheta) { return why }
        live.edit { d in
            let id = newNodeID(d.nodes(at: top == 0 ? [] : [top]))
            d.editNodes(top) { nodes in
                var n = Package.Node()
                n.file.kind = kindPhiTheta
                n.file.at = Package.At(phi: at.phi, theta: at.theta, r: at.r)
                nodes[id] = n
            }
            d.editNodes(at: linkAt) { nodes in
                nodes[id, default: Package.Node()].links[link.from] = link.file
            }
            d.editLink(u, link.from, near: linkAt) { $0.next = ($0.next ?? []) + [id] }
        }
        return nil
    }

    @MainActor
    static func addChainLink(_ live: Package.Live, top: Int, linkAt: [Int], link: Link.Link, after u: String) -> String? {
        if let why = refuseStructural(live.url, kind: nil) { return why }
        if live.doc.nodes(top)[link.to] == nil {
            return "\(link.name): there is no node \(link.to), so the link is not made"
        }
        if let why = live.doc.held(link.from, link.to, near: linkAt) {
            return why
        }
        live.edit { d in
            d.editNodes(at: linkAt) { nodes in
                nodes[link.to, default: Package.Node()].links[link.from] = link.file
            }
            d.editLink(u, link.from, near: linkAt) { $0.next = ($0.next ?? []) + [link.to] }
        }
        return nil
    }

    @MainActor
    static func chainLink(_ live: Package.Live, at: [Int], _ l: Link.Link, to up: Link.Link) -> String? {
        if let why = refuseStructural(live.url, kind: nil) { return why }
        live.edit { d in
            d.chain(l.from, l.to, after: up.from, near: at)
        }
        return nil
    }

    @MainActor
    static func deleteNode(_ live: Package.Live, _ id: String) -> String? {
        if let why = refuseStructural(live.url, kind: nil) { return why }
        live.edit { d in
            d.nodes[id] = nil
            for k in Array(d.nodes.keys) {
                let kept = d.nodes[k]?.edges.filter { $0.value.target != id } ?? [:]
                d.nodes[k]?.edges = kept
            }
        }
        return nil
    }

    @MainActor
    static func removeLinkNode(_ live: Package.Live, top: Int, _ id: String) -> String? {
        if let why = refuseStructural(live.url, kind: nil) { return why }
        live.edit { d in
            let w = top == 0 ? [] : [top]
            for (from, to) in d.linksTouching(id, near: w) {
                d.unlink(from, to, near: w)
            }
            if top == 0 {
                dropNode(&d.nodes, id)
                for k in Array(d.steps.keys) {
                    d.steps[k]?.dropNode(id)
                }
            } else {
                d.steps[top]?.dropNode(id)
            }
        }
        return nil
    }

    static func dropNode(_ nodes: inout [String: Package.Node], _ id: String) {
        nodes[id] = nil
        for k in Array(nodes.keys) {
            nodes[k]?.links[id] = nil
            if nodes[k]?.file.selected == id {
                nodes[k]?.file.selected = nil
            }
        }
    }
}

extension Package.Step {
    mutating func dropNode(_ id: String) {
        Dispatch.dropNode(&nodes, id)
        for k in Array(steps.keys) {
            steps[k]?.dropNode(id)
        }
    }
}
