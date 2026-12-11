import Foundation

extension Pairs {
    public static let filePairs = "pairs.bin"
    static let pairsMagic = "PAIR"
    static let pairsVersion: UInt32 = 1

    public struct File: Sendable, Hashable {
        public var places: [String: Links.Place]
        public var pairs: [Link.Link]

        public init(places: [String: Links.Place] = [:], pairs: [Link.Link] = []) {
            self.places = places
            self.pairs = pairs
        }
    }

    public struct FileError: Error, CustomStringConvertible {
        public let description: String
    }

    public static func filePath(_ stepRoot: URL) -> URL { stepRoot.appending(path: filePairs) }

    static func bytesBefore(_ a: String, _ b: String) -> Bool { a.utf8.lexicographicallyPrecedes(b.utf8) }

    static func encodeFile(_ f: File) -> Data {
        var w = Files.ByteWriter()
        w.raw(pairsMagic)
        w.int(pairsVersion)
        let ids = f.places.keys.sorted(by: bytesBefore)
        w.int(UInt32(ids.count))
        for id in ids {
            let at = f.places[id]!
            w.str(id)
            w.double(at.r)
            w.double(at.phi)
            w.double(at.theta)
        }
        let pairs = f.pairs.enumerated().sorted { a, b in
            a.element.name == b.element.name ? a.offset < b.offset : bytesBefore(a.element.name, b.element.name)
        }.map(\.element)
        w.int(UInt32(pairs.count))
        for l in pairs {
            w.str(l.from)
            w.str(l.to)
            for v in [l.delta.phi, l.delta.theta, l.delta.r, l.delta.s] {
                w.int(Int64(v))
            }
        }
        return w.data
    }

    public static func writeFile(_ url: URL, _ f: File) throws {
        try Files.writeIfChanged(url, encodeFile(f))
    }

    public static func readFile(_ url: URL) throws -> File? {
        let data: Data
        do {
            data = try Data(contentsOf: url, options: .alwaysMapped)
        } catch CocoaError.fileReadNoSuchFile {
            return nil
        }
        let path = url.path
        var r = Files.ByteReader(data)
        guard r.hasPrefix(pairsMagic) else {
            throw FileError(description: "Pairs.ReadFile: \(path) does not start with \"\(pairsMagic)\", so it is not a pairs file")
        }
        let ver = (try? r.int(UInt32.self)) ?? 0
        guard ver == pairsVersion else {
            throw FileError(description: "Pairs.ReadFile: \(path) is version \(ver), and this build reads version \(pairsVersion)")
        }
        var f = File()
        var n: UInt32
        do { n = try r.int(UInt32.self) } catch {
            throw FileError(description: "Pairs.ReadFile: \(path) ends inside its header: \(error)")
        }
        for i in 0..<n {
            do {
                let id = try r.str()
                let v = try r.doubles(3)
                f.places[id] = Links.Place(phi: v[1], theta: v[2], r: v[0])
            } catch {
                throw FileError(description: "Pairs.ReadFile: \(path) ends inside place \(i): \(error)")
            }
        }
        do { n = try r.int(UInt32.self) } catch {
            throw FileError(description: "Pairs.ReadFile: \(path) ends before its pair count: \(error)")
        }
        for i in 0..<n {
            let from = Result { () throws(Files.ReadError) in try r.str() }
            let to = Result { () throws(Files.ReadError) in try r.str() }
            do {
                let fr = try from.get()
                let t = try to.get()
                let d = try r.ints(4, Int64.self)
                f.pairs.append(Link.Link(from: fr, to: t, delta: Link.Sum(phi: Int(d[0]), theta: Int(d[1]), r: Int(d[2]), s: Int(d[3]))))
            } catch {
                throw FileError(description: "Pairs.ReadFile: \(path) ends inside pair \(i): \(error)")
            }
        }
        return f
    }
}
