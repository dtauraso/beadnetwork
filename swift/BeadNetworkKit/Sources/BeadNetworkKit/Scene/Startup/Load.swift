import Foundation

public enum Startup {
    public typealias Reload = @MainActor (_ change: @escaping @MainActor () throws -> Void) -> Void

    public struct LoadError: Error, CustomStringConvertible {
        public let description: String
    }

    public struct Scene: Sendable {
        public let path: URL
        let records: Records
        let top: Int
        let frame: Link.Frame
        public let sphere: SceneSphere?
        let running: Running

        @MainActor var places: [Int: Places.Handle] { running.handles }

        var sceneCenter: Link.Vec3 { sphere?.center ?? .zero }

        public func stop() async { await running.stop() }
    }

    @MainActor
    final class Running {
        var places: [(Places.Handle, Task<Void, Never>)] = []
        var pairs: [(Pairs.Handle, Task<Void, Never>)] = []
        var listening: [Task<Void, Never>] = []
        var handles: [Int: Places.Handle] = [:]

        func start(_ n: Int, _ at: Places.Place, s: Int, frame: Link.Frame) -> Places.Handle {
            var p = at
            p.ref.rescale(s)
            let (h, t) = Places.start(p, frame: frame)
            places.append((h, t))
            handles[n] = h
            return h
        }

        func stop(_ n: Int) { handles.removeValue(forKey: n)?.stop() }

        func stop() async {
            for (h, _) in pairs {
                h.stop()
            }
            for (_, t) in pairs {
                await t.value
            }
            for (h, _) in places {
                h.stop()
            }
            for (_, t) in places {
                await t.value
            }
            for t in listening {
                await t.value
            }
        }
    }

    @MainActor
    public static func open(_ path: URL) throws -> Scene {
        let r = try records(path)
        r.numberOnce()
        let scene = try load(path, r)
        dropFolders(path)
        return scene
    }

    static func dropFolders(_ path: URL) {
        let fm = FileManager.default
        for name in [Package.dirSteps, Package.dirNodes, Package.fileScene] {
            let old = path.appending(path: name)
            guard fm.fileExists(atPath: old.path) else { continue }
            do {
                try fm.removeItem(at: old)
            } catch {
                RingFiles.log.fault("Startup.dropFolders: \(name, privacy: .public): \(String(describing: error), privacy: .public)")
            }
        }
    }

    @MainActor
    public static func doc(_ path: URL) throws -> Package.Doc {
        let file = path.appending(path: Records.name)
        return FileManager.default.fileExists(atPath: file.path) ? try Records(file).doc : try Package.read(path)
    }

    @MainActor
    static func records(_ path: URL) throws -> Records {
        let file = path.appending(path: Records.name), fm = FileManager.default
        if !fm.fileExists(atPath: file.path) {
            var doc = try Package.read(path)
            doc.convertOld()
            let making = path.appending(path: Records.name + ".making")
            if fm.fileExists(atPath: making.path) {
                try fm.removeItem(at: making)
            }
            let r = try Records(making)
            try r.take(doc)
            r.takeView(path)
            try r.flush()
            try fm.moveItem(at: making, to: file)
        }
        return try Records(file)
    }

    @MainActor
    static func load(_ path: URL, _ r: Records) throws -> Scene {
        let f = r.frame, top = Scenes.openTop(path, r), nodes = r.all(top, .nodes)
        let c = try Scenes.frame(f)
        _ = try Topology.validateNodeIDs(nodes.map(r.text))
        if f.rho <= 0 && !nodes.isEmpty {
            throw LoadError(description: "the scene has no rho, the length of one unit of r")
        }
        let frame = Link.Frame(rho: f.rho, cr: c.constantR, tphi: c.maxIndexPhi, ttheta: c.maxIndexTheta)
        let running = Running()
        for n in nodes {
            guard r[n, Field.Node.has] == 1 else {
                throw LoadError(description: "node \"\(r.text(n))\" has no polar — a φ, θ node is placed on the scene sphere by its own polar, and has nowhere to stand without one")
            }
            Links.mustBeRefCount(r.text(n), r.place(n).ref)
            _ = running.start(n, r.place(n), s: max(1, r[top, Field.Step.s]), frame: frame)
        }
        return Scene(path: path, records: r, top: top, frame: frame, sphere: sphere(f), running: running)
    }
}
