import Foundation
import os

public enum Files {
    static let log = Logger(subsystem: "BeadNetwork", category: "Files")

    public struct LeafError: Error, CustomStringConvertible {
        public let description: String
    }

    public protocol Leaf: Sendable {
        init(leaf raw: Data) throws(LeafError)
        var leafBytes: Data { get }
    }

    public static func logPersistErr(_ label: String, _ url: URL, _ err: any Error) {
        log.error("\(label, privacy: .public): persist \(url.path, privacy: .public): \(String(describing: err), privacy: .public)")
    }

    static func mapped(_ url: URL) -> Data? {
        try? Data(contentsOf: url, options: .alwaysMapped)
    }

    public static func read<T: Leaf>(_ url: URL, as: T.Type = T.self) -> T? {
        guard let raw = mapped(url) else { return nil }
        do {
            return try T(leaf: raw)
        } catch {
            logPersistErr("valuefile: CORRUPT LEAF", url, error)
            return nil
        }
    }

    public static func writeAtomic(_ url: URL, _ v: some Leaf) throws {
        try writeBytesAtomic(url, v.leafBytes)
    }

    public static func writeAtomicIfChanged(_ url: URL, _ v: some Leaf) throws {
        try writeIfChanged(url, v.leafBytes)
    }

    public static func writeIfChanged(_ url: URL, _ out: Data) throws {
        if let prev = mapped(url), prev == out { return }
        try writeBytesAtomic(url, out)
    }

    static func writeBytesAtomic(_ url: URL, _ out: Data) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try out.write(to: url, options: .atomic)
    }

    static func int64(_ raw: Data) throws(LeafError) -> Int64 {
        guard raw.count == 8 else {
            throw LeafError(description: "valuefile: integer leaf is \(raw.count) bytes, want 8")
        }
        return Int64(littleEndian: raw.withUnsafeBytes { $0.loadUnaligned(as: Int64.self) })
    }

    static func bytes<T: FixedWidthInteger>(_ v: T) -> Data {
        withUnsafeBytes(of: v.littleEndian) { Data($0) }
    }
}

extension Bool: Files.Leaf {
    public init(leaf raw: Data) throws(Files.LeafError) {
        guard raw.count == 1 else {
            throw Files.LeafError(description: "valuefile: bool leaf is \(raw.count) bytes, want 1")
        }
        self = raw[raw.startIndex] != 0
    }

    public var leafBytes: Data { Data([self ? 1 : 0]) }
}

extension Int64: Files.Leaf {
    public init(leaf raw: Data) throws(Files.LeafError) { self = try Files.int64(raw) }
    public var leafBytes: Data { Files.bytes(self) }
}

extension Int: Files.Leaf {
    public init(leaf raw: Data) throws(Files.LeafError) { self = Int(try Files.int64(raw)) }
    public var leafBytes: Data { Files.bytes(Int64(self)) }
}

extension Int32: Files.Leaf {
    public init(leaf raw: Data) throws(Files.LeafError) { self = Int32(truncatingIfNeeded: try Files.int64(raw)) }
    public var leafBytes: Data { Files.bytes(Int64(self)) }
}

extension Double: Files.Leaf {
    public init(leaf raw: Data) throws(Files.LeafError) {
        guard raw.count == 8 else {
            throw Files.LeafError(description: "valuefile: float leaf is \(raw.count) bytes, want 8")
        }
        self = Double(bitPattern: UInt64(littleEndian: raw.withUnsafeBytes { $0.loadUnaligned(as: UInt64.self) }))
    }

    public var leafBytes: Data { Files.bytes(bitPattern) }
}

extension String: Files.Leaf {
    public init(leaf raw: Data) throws(Files.LeafError) { self = String(decoding: raw, as: UTF8.self) }
    public var leafBytes: Data { Data(utf8) }
}
