import Foundation

public enum Scalar {
    public static func write(_ url: URL, _ v: Int32) throws {
        try Files.writeBytesAtomic(url, Files.bytes(v))
    }

    public static func load(_ url: URL, _ def: Int, _ least: Int) -> Int {
        guard let raw = try? Data(contentsOf: url) else { return def }
        if raw.count != 4 {
            Files.log.error("sheet scalar: \(url.path, privacy: .public) is \(raw.count) bytes, want 4")
            return def
        }
        let v = Int(Int32(littleEndian: raw.withUnsafeBytes { $0.loadUnaligned(as: Int32.self) }))
        return v < least ? def : v
    }
}
