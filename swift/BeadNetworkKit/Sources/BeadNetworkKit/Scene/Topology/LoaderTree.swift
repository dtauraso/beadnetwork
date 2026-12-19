import Foundation

public enum Topology {
    public struct LoadError: Error, CustomStringConvertible {
        public let description: String
    }

    public struct Node: Sendable, Hashable {
        public var id: String
        public var type: String
        public var at: Links.PolarCounts?
        public var ref = Links.Ref()
    }

    public struct Spec: Sendable {
        public var nodes: [Node] = []
        public var rowCount = 0
        public var constants = polarindex.SceneConstants()
        public var links: [Link.Link] = []
        public var selected: [String: String] = [:]
        public var rho = 0.0
    }

    static func validateNodeIDs(_ names: [String]) throws -> Int {
        var rowCount = 0
        var seen: [Int: String] = [:]
        for name in names {
            guard let n = Int(name) else {
                throw LoadError(description: "nodes: \"\(name)\" is not a numeric id")
            }
            if n < 1 {
                throw LoadError(description: "nodes: \"\(name)\" has id \(n), but node ids are 1-based (must be >= 1)")
            }
            if let prev = seen[n] {
                throw LoadError(description: "nodes: \"\(prev)\" and \"\(name)\" both parse to id \(n) — duplicate node id")
            }
            seen[n] = name
            rowCount = max(rowCount, n)
        }
        return rowCount
    }

    public static func linkFrame(_ spec: Spec) throws -> Link.Frame {
        if spec.rho <= 0, let first = spec.nodes.first {
            throw LoadError(description: "Topology.linkFrame: the scene.json has no rho, and the radius of a \(first.type) node that stands in for it is drawn geometry, which comes with the rings (P44–P61)")
        }
        let c = spec.constants
        return Link.Frame(rho: spec.rho, cr: c.constantR, tphi: c.maxIndexPhi, ttheta: c.maxIndexTheta)
    }

    public static func linkSeed(_ spec: Spec, s: Int, tickMs: Int) throws -> Links.Seed {
        var sd = Links.Seed(frame: try linkFrame(spec), s: s, links: spec.links, selected: spec.selected, tickMs: tickMs)
        for n in spec.nodes {
            sd.refs[n.id] = n.ref
            Links.mustBeRefCount(n.id, n.ref)
            if let at = n.at {
                sd.polars[n.id] = at
            }
        }
        return sd
    }
}
