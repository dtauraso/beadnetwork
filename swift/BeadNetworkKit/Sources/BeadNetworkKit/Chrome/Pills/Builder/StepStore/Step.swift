import Foundation

public enum StepStore {
    public static let dirPress = "press"
    public static let dirSteps = "steps"
    public static let dirNodes = "nodes"
    public static let fileLockPhi = "lock-phi.bin"
    public static let fileLockTheta = "lock-theta.bin"
    public static let fileLockR = "lock-r.bin"
    public static let fileLockOnPhi = "lock-on-phi.bin"
    public static let fileLockOnTheta = "lock-on-theta.bin"
    public static let fileLockOnR = "lock-on-r.bin"
    public static let fileLockOnBoth = "lock-on-both.bin"
    public static let filePlayScale = "play-scale.bin"
    public static let fileStepName = "name.bin"

    public struct LockOn: Sendable, Hashable {
        public var phi = false
        public var theta = false
        public var r = false
    }

    public struct Step: Sendable, Hashable {
        public var lockAll = Axis.Ints()
        public var on = LockOn()
        public var both = false
        public var scale = 0

        public var playScale: Int { max(1, scale) }

        public var locks: Axis.Ints {
            var l = lockAll
            if !on.phi { l.phi = 0 }
            if !on.theta { l.theta = 0 }
            if !on.r { l.r = 0 }
            return l
        }
    }

    public static func pressDir(_ root: URL) -> URL { root.appending(path: dirPress, directoryHint: .isDirectory) }

    public static func nodePressDir(_ root: URL, _ id: String) -> URL {
        root.appending(path: dirNodes).appending(path: id).appending(path: dirPress, directoryHint: .isDirectory)
    }

    public static func stepsDir(_ root: URL) -> URL { root.appending(path: dirSteps, directoryHint: .isDirectory) }

    public static func stepDir(_ root: URL, _ step: Int) -> URL {
        stepsDir(root).appending(path: String(step), directoryHint: .isDirectory)
    }

    public static func readStepNumbers(_ root: URL) -> [Int] {
        let urls = (try? FileManager.default.contentsOfDirectory(at: stepsDir(root), includingPropertiesForKeys: [.isDirectoryKey])) ?? []
        return urls.compactMap { u -> Int? in
            guard let n = Int(u.lastPathComponent), n > 0,
                  (try? u.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true else { return nil }
            return n
        }.sorted()
    }

    static func readIfExists<T: Files.Leaf>(_ url: URL, _ v: inout T) {
        if let got = Files.read(url, as: T.self) {
            v = got
        }
    }

    public static func readStep(_ dir: URL) -> Step {
        var s = Step()
        readIfExists(dir.appending(path: fileLockPhi), &s.lockAll.phi)
        readIfExists(dir.appending(path: fileLockTheta), &s.lockAll.theta)
        readIfExists(dir.appending(path: fileLockR), &s.lockAll.r)
        s.on = LockOn(phi: s.lockAll.phi != 0, theta: s.lockAll.theta != 0, r: s.lockAll.r != 0)
        readIfExists(dir.appending(path: fileLockOnPhi), &s.on.phi)
        readIfExists(dir.appending(path: fileLockOnTheta), &s.on.theta)
        readIfExists(dir.appending(path: fileLockOnR), &s.on.r)
        readIfExists(dir.appending(path: fileLockOnBoth), &s.both)
        readIfExists(dir.appending(path: filePlayScale), &s.scale)
        return s
    }

    public static func writeStep(_ dir: URL, _ s: Step) throws {
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let ints: [(String, Int)] = [(fileLockPhi, s.lockAll.phi), (fileLockTheta, s.lockAll.theta), (fileLockR, s.lockAll.r), (filePlayScale, s.playScale)]
        for (name, v) in ints {
            try Files.writeAtomicIfChanged(dir.appending(path: name), v)
        }
        let bools: [(String, Bool)] = [(fileLockOnPhi, s.on.phi), (fileLockOnTheta, s.on.theta), (fileLockOnR, s.on.r), (fileLockOnBoth, s.both)]
        for (name, v) in bools {
            try Files.writeAtomicIfChanged(dir.appending(path: name), v)
        }
    }

    public static func pathKey(_ p: [Int]) -> String { p.map(String.init).joined(separator: "/") }

    public static func parsePath(_ s: String) -> [Int] {
        s.split(separator: "/", omittingEmptySubsequences: false).compactMap { part in
            guard let n = Int(part), n > 0 else { return nil }
            return n
        }
    }

    public static func levelPath(_ level: String) -> [Int] {
        let parts = level.split(separator: "/", omittingEmptySubsequences: false).map(String.init)
        var p: [Int] = []
        var i = 1
        while i < parts.count {
            if let n = Int(parts[i]), parts[i - 1] == dirSteps {
                p.append(n)
            }
            i += 2
        }
        return p
    }

    public static func levelOf(_ p: [Int]) -> String {
        p.map { "\(dirSteps)/\($0)" }.joined(separator: "/")
    }
}
