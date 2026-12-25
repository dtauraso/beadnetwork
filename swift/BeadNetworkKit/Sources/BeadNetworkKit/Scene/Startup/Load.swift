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

        var sceneCenter: Link.Vec3 { sphere?.center ?? .zero }

        public func stop() async { await running.stop() }
    }

    struct Live<Handle: Sendable>: Sendable {
        let handle: Handle
        let task: Task<Void, Never>
        let listener: Task<Void, Never>
    }

    @MainActor
    final class Running {
        var nodes: [Int: Live<Places.Handle>] = [:]
        var pairs: [Int: Live<Pairs.Handle>] = [:]
        var closed = false

        func stop() async {
            closed = true
            let pairs = pairs.values, nodes = nodes.values
            pairs.forEach { $0.handle.stop() }
            for p in pairs {
                await p.task.value
                await p.listener.value
            }
            nodes.forEach { $0.handle.stop() }
            for n in nodes {
                await n.task.value
                await n.listener.value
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
        let f = r.frame, top = Scenes.openTop(path, r)
        let c = try Scenes.frame(f)
        if f.rho <= 0 && r[top, Line.nodes.count] > 0 {
            throw LoadError(description: "the scene has no rho, the length of one unit of r")
        }
        let frame = Link.Frame(rho: f.rho, cr: c.constantR, tphi: c.maxIndexPhi, ttheta: c.maxIndexTheta)
        return Scene(path: path, records: r, top: top, frame: frame, sphere: sphere(f), running: Running())
    }
}
