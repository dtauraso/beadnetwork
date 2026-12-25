import Foundation
import Observation

@MainActor
final class Records: Observable {
    nonisolated static let name = "nodes.records"
    static let values = 32
    static let size = 1024
    static let textAt = 512
    static let textMax = size - textAt - 8
    static let root = 1
    static let mark = 0x6265_6164_0001

    enum Kind: Int {
        case free, book, step, turn, link, node, branch, site, word
    }

    enum Word {
        static let kind = 0
        static let mark = 60
        static let free = 61
        static let used = 62
        static let numbered = 63
    }

    struct Failure: Error, CustomStringConvertible {
        let description: String
    }

    private let file: Int32
    private var base: UnsafeMutableRawPointer
    private var room: Int
    private let watching = ObservationRegistrar()

    init(_ url: URL) throws {
        let f = open(url.path, O_RDWR | O_CREAT, 0o644)
        guard f >= 0 else {
            throw Failure(description: "Records.init: \(url.path) did not open: \(String(cString: strerror(errno)))")
        }
        let bytes = Int(lseek(f, 0, SEEK_END)), new = bytes == 0
        let n = new ? 1024 : bytes / Self.size
        guard bytes % Self.size == 0, !new || ftruncate(f, off_t(n * Self.size)) == 0, let p = Self.map(f, n) else {
            close(f)
            throw Failure(description: "Records.init: \(url.path) is \(bytes) bytes and could not be mapped as \(Self.size)-byte records")
        }
        if !new && p.load(fromByteOffset: Word.mark * 8, as: Int.self) != Self.mark {
            munmap(p, bytes)
            close(f)
            throw Failure(description: "Records.init: \(url.path) is not a scene's records")
        }
        file = f
        base = p
        room = n
        if new {
            self[0, Word.kind] = Kind.book.rawValue
            self[0, Word.used] = 1
            self[0, Word.mark] = Self.mark
            _ = make(.step)
        }
    }

    isolated deinit {
        munmap(base, room * Self.size)
        close(file)
    }

    private static func map(_ f: Int32, _ n: Int) -> UnsafeMutableRawPointer? {
        let p = mmap(nil, n * size, PROT_READ | PROT_WRITE, MAP_SHARED, f, 0)
        return p == MAP_FAILED ? nil : p
    }

    private subscript(watch i: Int) -> Int { i }

    private func at(_ i: Int) -> UnsafeMutableRawPointer {
        if i < 0 || i >= room {
            preconditionFailure("Records.at: record \(i) is outside the file's \(room) — a link holds a position nothing was made at")
        }
        return base + i * Self.size
    }

    private func half(_ i: Int, _ w: Int) -> Int { i * 2 + (w < Self.values ? 0 : 1) }

    func flush() throws {
        guard msync(base, room * Self.size, MS_SYNC) == 0 else {
            throw Failure(description: "Records.flush: \(String(cString: strerror(errno)))")
        }
    }

    subscript(_ i: Int, _ w: Int) -> Int {
        get {
            watching.access(self, keyPath: \.[watch: half(i, w)])
            return at(i).load(fromByteOffset: w * 8, as: Int.self)
        }
        set {
            let p = at(i)
            if p.load(fromByteOffset: w * 8, as: Int.self) != newValue {
                watching.withMutation(of: self, keyPath: \.[watch: half(i, w)]) {
                    p.storeBytes(of: newValue, toByteOffset: w * 8, as: Int.self)
                }
            }
        }
    }

    subscript(real i: Int, _ w: Int) -> Double {
        get { Double(bitPattern: UInt64(bitPattern: Int64(self[i, w]))) }
        set { self[i, w] = Int(Int64(bitPattern: newValue.bitPattern)) }
    }

    func text(_ i: Int) -> String {
        watching.access(self, keyPath: \.[watch: half(i, Self.values)])
        let p = at(i) + Self.textAt, n = min(Self.textMax, max(0, p.load(as: Int.self)))
        return String(decoding: UnsafeRawBufferPointer(start: p + 8, count: n), as: UTF8.self)
    }

    func setText(_ i: Int, _ s: String) -> Bool {
        let b = Array(s.utf8)
        guard b.count <= Self.textMax else { return false }
        let p = at(i) + Self.textAt
        watching.withMutation(of: self, keyPath: \.[watch: half(i, Self.values)]) {
            (p + 8).copyMemory(from: b, byteCount: b.count)
            p.storeBytes(of: b.count, as: Int.self)
        }
        return true
    }

    func kind(_ i: Int) -> Kind { Kind(rawValue: self[i, Word.kind]) ?? .free }

    func make(_ k: Kind) -> Int {
        var i = self[0, Word.free]
        if i != 0 {
            self[0, Word.free] = self[i, Word.free]
            self[i, Word.free] = 0
        } else {
            i = self[0, Word.used]
            if i == room {
                grow()
            }
            self[0, Word.used] = i + 1
        }
        self[i, Word.kind] = k.rawValue
        return i
    }

    func free(_ i: Int) {
        let next = self[0, Word.free], p = at(i)
        watching.withMutation(of: self, keyPath: \.[watch: half(i, 0)]) {
            watching.withMutation(of: self, keyPath: \.[watch: half(i, Self.values)]) {
                _ = p.initializeMemory(as: UInt8.self, repeating: 0, count: Self.size)
            }
        }
        self[i, Word.free] = next
        self[0, Word.free] = i
    }

    private func grow() {
        let n = room * 2
        guard ftruncate(file, off_t(n * Self.size)) == 0, let p = Self.map(file, n) else {
            preconditionFailure("Records.grow: the file could not grow to \(n) records: \(String(cString: strerror(errno)))")
        }
        munmap(base, room * Self.size)
        base = p
        room = n
    }
}
