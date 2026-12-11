import Foundation

public enum Topology {
    public struct LoadError: Error, CustomStringConvertible {
        public let description: String
    }

    public struct Node: Sendable, Hashable {
        public var id: String
        public var type: String
        public var at: Links.Place?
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

    static func dirNames(_ dir: URL) throws -> [String]? {
        do {
            return try FileManager.default.contentsOfDirectory(atPath: dir.path).sorted { $0.utf8.lexicographicallyPrecedes($1.utf8) }
        } catch CocoaError.fileReadNoSuchFile {
            return nil
        }
    }

    public static func loadTree(_ root: URL, step: URL? = nil) throws -> Spec {
        var spec = Spec()
        let nodesRoot = step ?? Scenes.nodesRoot(root)
        let nodesDir = Files.nodesDir(nodesRoot)
        let ids: [String]
        do {
            ids = try dirNames(nodesDir) ?? []
        } catch {
            throw LoadError(description: "loadTree: list nodes dir \(nodesDir.path): \(error)")
        }
        spec.rowCount = try validateNodeIDs(ids)
        spec.constants = try Scenes.loadSceneFrame(root)
        let places: [String: Links.Place]
        do {
            places = try Pairs.readFile(Pairs.filePath(nodesRoot))?.places ?? [:]
        } catch {
            throw LoadError(description: "loadTree: \(error)")
        }
        var placed = !ids.isEmpty
        for id in ids {
            let nodeDir = nodesDir.appending(path: id, directoryHint: .isDirectory)
            let n = try loadNodeBase(nodeDir, id, places)
            if n.at == nil {
                placed = false
            }
            spec.nodes.append(n)
            do {
                let (links, selected) = try Store.readIn(nodeDir)
                spec.links += links
                if !selected.isEmpty {
                    spec.selected[id] = selected
                }
            } catch {
                throw LoadError(description: "loadTree: node \"\(id)\" links: \(error)")
            }
        }
        spec.rho = Scenes.loadRho(root)
        if !placed {
            try Scenes.checkBeadGrid(root, spec.constants)
        }
        return spec
    }

    static func validateNodeIDs(_ names: [String]) throws -> Int {
        var rowCount = 0
        var seen: [Int: String] = [:]
        for name in names {
            guard let n = Int(name) else {
                throw LoadError(description: "loadTree: node directory \"\(name)\" is not a numeric id: strconv.Atoi: parsing \"\(name)\": invalid syntax")
            }
            if n < 1 {
                throw LoadError(description: "loadTree: node directory \"\(name)\" has id \(n), but node ids are 1-based (must be >= 1)")
            }
            if let prev = seen[n] {
                throw LoadError(description: "loadTree: node directories \"\(prev)\" and \"\(name)\" both parse to id \(n) — duplicate node id")
            }
            seen[n] = name
            rowCount = max(rowCount, n)
        }
        return rowCount
    }

    static func readPlace(_ dir: URL) -> Links.Place? {
        guard let phi = Files.read(dir.appending(path: Files.fileAtPhi), as: Double.self),
              let theta = Files.read(dir.appending(path: Files.fileAtTheta), as: Double.self),
              let r = Files.read(dir.appending(path: Files.fileAtR), as: Double.self) else { return nil }
        return Links.Place(phi: phi, theta: theta, r: r)
    }

    static func loadNodeBase(_ nodeDir: URL, _ id: String, _ places: [String: Links.Place]) throws -> Node {
        let (drag, base) = Files.placeDirs(nodeDir)
        guard let type = Files.read(base.appending(path: Files.fileType), as: String.self) else {
            throw LoadError(description: "loadTree: node \"\(id)\" has no \(Files.fileType)")
        }
        var n = Node(id: id, type: type, at: readPlace(base))
        if let at = readPlace(drag) {
            n.at = at
        }
        if let at = places[id] {
            n.at = at
        }
        let ref: Links.Ref?
        do {
            ref = try Store.readRef(nodeDir)
        } catch {
            throw LoadError(description: "loadTree: node \"\(id)\" grid: \(error)")
        }
        n.ref = ref ?? Links.Ref(
            phi: Files.read(drag.appending(path: Files.fileRefPhi), as: Int.self) ?? 0,
            theta: Files.read(drag.appending(path: Files.fileRefTheta), as: Int.self) ?? 0,
            s: Files.read(drag.appending(path: Files.fileRefS), as: Int.self) ?? 0)
        return n
    }

    public static func linkFrame(_ spec: Spec) throws -> Link.Frame {
        if spec.rho <= 0, let first = spec.nodes.first {
            throw LoadError(description: "Topology.linkFrame: the scene has no constants/rho.bin, and the radius of a \(first.type) node that stands in for it is drawn geometry, which comes with the rings (P44–P61)")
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
                sd.places[n.id] = at
            }
        }
        return sd
    }
}
