import Foundation

extension Scenes {
    public static let dirTopSteps = "steps"
    static let dirOldSeqs = "sequences"
    static let fileOpenStep = "open-step.bin"
    static let dirSceneNodes = "nodes"

    public struct SceneError: Error, CustomStringConvertible {
        public let description: String
    }

    public static func sFilePath(_ root: URL) -> URL { viewFilePath(root, "s.bin") }

    public static func tickMsFilePath(_ root: URL) -> URL { viewFilePath(root, "tick-ms.bin") }

    static func exists(_ url: URL) -> Bool { FileManager.default.fileExists(atPath: url.path) }

    public static func oldSequences(_ scene: URL) throws {
        if exists(scene.appending(path: dirOldSeqs)) {
            throw SceneError(description: "\(scene.path) still keeps its node sets in \(dirOldSeqs)/; run `go run ./scripts/migrate-top-steps \(scene.path)` to move them to \(dirTopSteps)/")
        }
    }

    public static func topStepsDir(_ scene: URL) -> URL { scene.appending(path: dirTopSteps, directoryHint: .isDirectory) }

    public static func topStepDir(_ scene: URL, _ k: Int) -> URL {
        topStepsDir(scene).appending(path: String(k), directoryHint: .isDirectory)
    }

    public static func stepRoots(_ scene: URL) -> [URL] {
        [scene] + topSteps(scene).map { topStepDir(scene, $0) }
    }

    public static func topSteps(_ scene: URL) -> [Int] {
        if exists(scene.appending(path: dirSceneNodes)) {
            return []
        }
        guard let urls = try? FileManager.default.contentsOfDirectory(at: topStepsDir(scene), includingPropertiesForKeys: [.isDirectoryKey]) else {
            return []
        }
        return urls.compactMap { u -> Int? in
            guard let k = Int(u.lastPathComponent), k > 0,
                  (try? u.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true else { return nil }
            return k
        }.sorted()
    }

    public static func openStepPath(_ scene: URL) -> [Int] {
        let raw = Files.read(viewFilePath(scene, fileOpenStep), as: String.self) ?? ""
        return raw.split(separator: "/", omittingEmptySubsequences: false).compactMap { p in
            guard let n = Int(p), n > 0 else { return nil }
            return n
        }
    }

    public static func openTopStep(_ scene: URL) -> Int {
        let tops = topSteps(scene)
        guard let first = tops.first else { return 0 }
        if let p = openStepPath(scene).first, tops.contains(p) {
            return p
        }
        return first
    }

    public static func nodesRoot(_ scene: URL) -> URL {
        let k = openTopStep(scene)
        return k > 0 ? topStepDir(scene, k) : scene
    }

    public static func openSFilePath(_ scene: URL) -> URL { sFilePath(nodesRoot(scene)) }
}
