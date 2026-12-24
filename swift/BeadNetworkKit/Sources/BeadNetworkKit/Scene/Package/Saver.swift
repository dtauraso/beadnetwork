import Foundation
import os

extension Package {
    static let log = Logger(subsystem: "BeadNetwork", category: "saver")

    public typealias Value = any Encodable & Sendable

    public struct Saver: Sendable {
        let inbox: AsyncStream<[URL: Value]>.Continuation
        let task: Task<Void, Never>

        public init() {
            let (files, inbox) = AsyncStream<[URL: Value]>.makeStream(bufferingPolicy: .bufferingNewest(1))
            self.inbox = inbox
            task = Task.detached(priority: .utility) {
                var was: [URL: Data] = [:]
                for await all in files {
                    for (url, v) in all {
                        do {
                            let data = try encode(v)
                            if was[url] != data {
                                try put(url, data)
                                was[url] = data
                            }
                        } catch {
                            log.fault("\(url.path, privacy: .public): \(String(describing: error), privacy: .public)")
                        }
                    }
                }
            }
        }

        public func send(_ files: [URL: Value]) { inbox.yield(files) }

        public func finish() async {
            inbox.finish()
            await task.value
        }
    }
}
