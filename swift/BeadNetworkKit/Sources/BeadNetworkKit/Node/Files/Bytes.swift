import Foundation

extension Files {
    public struct ByteWriter: Sendable {
        public private(set) var data = Data()

        public init() {}

        public mutating func raw(_ s: String) { data.append(contentsOf: s.utf8) }

        public mutating func int<T: FixedWidthInteger>(_ v: T) {
            withUnsafeBytes(of: v.littleEndian) { data.append(contentsOf: $0) }
        }

        public mutating func double(_ v: Double) { int(v.bitPattern) }

        public mutating func str(_ s: String) {
            let b = Array(s.utf8)
            int(UInt16(truncatingIfNeeded: b.count))
            data.append(contentsOf: b.prefix(Int(UInt16.max)))
        }
    }

    public enum ReadError: Error, CustomStringConvertible {
        case eof
        case unexpectedEOF

        public var description: String {
            switch self {
            case .eof: "EOF"
            case .unexpectedEOF: "unexpected EOF"
            }
        }
    }

    public struct ByteReader: Sendable {
        let data: Data
        var at: Data.Index

        public init(_ data: Data) {
            self.data = data
            at = data.startIndex
        }

        public var remaining: Int { data.endIndex - at }

        public mutating func hasPrefix(_ magic: String) -> Bool {
            let m = Data(magic.utf8)
            guard data[at...].starts(with: m) else { return false }
            at += m.count
            return true
        }

        mutating func take(_ n: Int) throws(ReadError) -> Data {
            if n == 0 { return Data() }
            if remaining == 0 { throw .eof }
            if remaining < n {
                at = data.endIndex
                throw .unexpectedEOF
            }
            defer { at += n }
            return data[at..<at + n]
        }

        public mutating func int<T: FixedWidthInteger>(_: T.Type = T.self) throws(ReadError) -> T {
            let b = try take(MemoryLayout<T>.size)
            return T(littleEndian: b.withUnsafeBytes { $0.loadUnaligned(as: T.self) })
        }

        public mutating func double() throws(ReadError) -> Double {
            Double(bitPattern: try int(UInt64.self))
        }

        public mutating func ints<T: FixedWidthInteger>(_ n: Int, _: T.Type = T.self) throws(ReadError) -> [T] {
            var b = ByteReader(try take(n * MemoryLayout<T>.size))
            return (0..<n).map { _ in try! b.int(T.self) }
        }

        public mutating func doubles(_ n: Int) throws(ReadError) -> [Double] {
            try ints(n, UInt64.self).map(Double.init(bitPattern:))
        }

        public mutating func str() throws(ReadError) -> String {
            let n = try int(UInt16.self)
            return String(decoding: try take(Int(n)), as: UTF8.self)
        }
    }
}
