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
    static func addChainNode(_ live: Package.Live, top: Int, at: Links.PolarCounts, linkAt: [Int], link: Link.Link) -> String? {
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
        }
        return nil
    }

    @MainActor
    static func chainLink(_ live: Package.Live, at: [Int], _ l: Link.Link, to up: Link.Link) -> String? {
        if let why = refuseStructural(live.url, kind: nil) { return why }
        live.edit { d in
            d.editNodes(at: at) { nodes in
                nodes[l.to]?.links[l.from]?.chainedFrom = up.from
            }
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
            d.editNodes(top) { nodes in
                nodes[id] = nil
                for k in Array(nodes.keys) {
                    nodes[k]?.links[id] = nil
                    if nodes[k]?.file.selected == id {
                        nodes[k]?.file.selected = nil
                    }
                }
            }
        }
        return nil
    }
}
