import Foundation
import os

extension Package {
    static let log = Logger(subsystem: "BeadNetwork", category: "saver")

    static func onDisk(_ scene: URL) -> [String] {
        let base = scene.standardizedFileURL.path + "/"
        guard let walk = FileManager.default.enumerator(at: scene, includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles]) else {
            return []
        }
        var out: [String] = []
        for case let u as URL in walk where (try? u.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true {
            let p = u.standardizedFileURL.path
            if p.hasPrefix(base) {
                out.append(String(p.dropFirst(base.count)))
            }
        }
        return out
    }

    static func pruneDirs(_ scene: URL, _ path: String) {
        let fm = FileManager.default
        var dir = scene.appending(path: path).deletingLastPathComponent()
        let top = scene.standardizedFileURL.path
        while dir.standardizedFileURL.path.count > top.count {
            guard let left = try? fm.contentsOfDirectory(atPath: dir.path), left.allSatisfy({ $0.hasPrefix(".") }) else {
                return
            }
            try? fm.removeItem(at: dir)
            dir = dir.deletingLastPathComponent()
        }
    }

    static func holder(_ path: String) -> Bool {
        [fileScene, fileNode, fileStep].contains((path as NSString).lastPathComponent)
    }

    static func holdersFirst(_ paths: [String]) -> [String] {
        var held: [String] = []
        var rest: [String] = []
        for p in paths {
            if holder(p) {
                held.append(p)
            } else {
                rest.append(p)
            }
        }
        return held.sorted() + rest.sorted()
    }

    public static func save(_ scene: URL, _ files: FileMap, was: FileMap?) throws -> FileMap {
        let fm = FileManager.default
        for path in holdersFirst(Array(files.keys)) {
            guard let data = files[path] else { continue }
            let url = scene.appending(path: path)
            if let was {
                if was[path] == data {
                    continue
                }
            } else if (try? Data(contentsOf: url)) == data {
                continue
            }
            try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: url, options: .atomic)
        }
        let gone = was.map { Array($0.keys) } ?? onDisk(scene)
        for path in holdersFirst(gone).reversed() where files[path] == nil {
            let url = scene.appending(path: path)
            if fm.fileExists(atPath: url.path) {
                try fm.removeItem(at: url)
            }
            pruneDirs(scene, path)
        }
        return files
    }

    public struct Saver: Sendable {
        let inbox: AsyncStream<Doc>.Continuation

        public init(_ scene: URL) {
            let (docs, inbox) = AsyncStream<Doc>.makeStream(bufferingPolicy: .bufferingNewest(1))
            self.inbox = inbox
            Task.detached(priority: .utility) {
                var was: FileMap?
                for await doc in docs {
                    do {
                        was = try save(scene, files(doc), was: was)
                    } catch {
                        was = nil
                        log.fault("\(scene.path, privacy: .public): \(String(describing: error), privacy: .public)")
                    }
                }
            }
        }

        public func send(_ doc: Doc) {
            inbox.yield(doc)
        }

        public func finish() {
            inbox.finish()
        }
    }
}
