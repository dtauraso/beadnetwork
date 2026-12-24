import Foundation
import os

extension RingFiles {
    static let log = Logger(subsystem: "BeadNetwork", category: "ring-saver")

    static func put(_ url: URL, _ v: some Encodable) throws {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        var data = try e.encode(v)
        data.append(0x0A)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: .atomic)
    }

    static func editScene(_ scene: URL, _ change: (inout SceneFile) -> Void) throws {
        var f = try get(sceneFile(scene), as: SceneFile.self)
        change(&f)
        try put(sceneFile(scene), f)
    }

    static func removeNode(_ scene: URL, _ id: String) throws {
        for other in try names(scene.appending(path: dirNodes)) where other != id {
            for (label, e) in try readNode(scene, other).edges where e.target == id {
                try FileManager.default.removeItem(at: edgeFile(scene, other, label))
            }
        }
        try FileManager.default.removeItem(at: nodeDir(scene, id))
    }

    struct Saver: Sendable {
        let inbox: AsyncStream<Node>.Continuation
        let task: Task<Void, Never>

        init(_ scene: URL, _ id: String) {
            let (nodes, inbox) = AsyncStream<Node>.makeStream(bufferingPolicy: .bufferingNewest(1))
            self.inbox = inbox
            task = Task.detached(priority: .utility) {
                var was: Node?
                for await n in nodes {
                    do {
                        if was?.file != n.file {
                            try put(nodeFile(scene, id), n.file)
                        }
                        for (label, e) in n.edges where was?.edges[label] != e {
                            try put(edgeFile(scene, id, label), e)
                        }
                        was = n
                    } catch {
                        log.fault("node \(id, privacy: .public): \(String(describing: error), privacy: .public)")
                    }
                }
            }
        }

        func send(_ n: Node) { inbox.yield(n) }

        func finish() async {
            inbox.finish()
            await task.value
        }
    }
}
