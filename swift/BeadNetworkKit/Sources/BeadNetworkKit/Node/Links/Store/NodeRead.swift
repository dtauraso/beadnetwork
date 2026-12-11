import Foundation

extension Store {
    public struct ReadError: Error, CustomStringConvertible {
        public let description: String
    }

    static func zero(_ c: Cell?) -> Bool {
        switch c {
        case .int(let v): v == 0
        case .float(let v): v == 0
        case nil: true
        }
    }

    static func int(_ c: Cell?) -> Int {
        switch c {
        case .int(let v): return Int(v)
        case .float(let f):
            if f >= 9223372036854775808.0 { return Int.max }
            if f < -9223372036854775808.0 { return Int.min }
            return Int(f)
        case nil: return 0
        }
    }

    static func getCell(_ r: inout Files.ByteReader) throws(Files.ReadError) -> Cell {
        try r.int(UInt8.self) == 1 ? .int(try r.int(Int64.self)) : .float(try r.double())
    }

    static func readNodeRows(_ url: URL) throws -> (id: String, rows: [Row])? {
        let data: Data
        do {
            data = try Data(contentsOf: url, options: .alwaysMapped)
        } catch CocoaError.fileReadNoSuchFile {
            return nil
        }
        var r = Files.ByteReader(data)
        guard r.hasPrefix(nodeMagic) else {
            throw ReadError(description: "Store.ReadNodeRows: \(url.path) does not start with \"\(nodeMagic)\", so it is not a node file")
        }
        let ver = (try? r.int(UInt32.self)) ?? 0
        guard ver == nodeVersion else {
            throw ReadError(description: "Store.ReadNodeRows: \(url.path) is \(nodeMagic) version \(ver), and this build reads version \(nodeVersion)")
        }
        let id = (try? r.str()) ?? ""
        let n: UInt32
        do {
            n = try r.int(UInt32.self)
        } catch {
            throw ReadError(description: "Store.ReadNodeRows: \(url.path) ends inside its header: \(error)")
        }
        var rows: [Row] = []
        for i in 0..<Int(n) {
            let band = (try? r.str()) ?? ""
            let name = (try? r.str()) ?? ""
            do {
                rows.append(Row(band: band, name: name, cell: try getCell(&r)))
            } catch {
                throw ReadError(description: "Store.ReadNodeRows: \(url.path) ends inside row \(i) (\(band) \(name)): \(error)")
            }
        }
        return (id, rows)
    }

    public static func readNode(_ url: URL) throws -> Links.Node? {
        guard let (id, rows) = try readNodeRows(url) else { return nil }
        var bands: [String] = []
        var byBand: [String: [String: Cell]] = [:]
        for row in rows {
            if case .float(let f) = row.cell, f.isNaN {
                throw ReadError(description: "Store.ReadNode: \(url.path) row \(row.band) \(row.name) holds NaN — every cell is a number the node wrote")
            }
            if byBand[row.band] == nil {
                bands.append(row.band)
            }
            byBand[row.band, default: [:]][row.name] = row.cell
        }
        let nodeBand = byBand[bandNode] ?? [:]
        var n = Links.Node(id: id, ref: Links.Ref(phi: int(nodeBand["ref Δφ"]), theta: int(nodeBand["ref Δθ"]), s: int(nodeBand["ref s"])))
        for band in bands {
            let vs = byBand[band] ?? [:]
            guard !zero(vs[rowPresent]), band.hasPrefix(bandIn) else { continue }
            let d = Link.Sum(phi: int(vs[rowDeltaPhi]), theta: int(vs[rowDeltaTheta]), r: int(vs[rowDeltaR]), s: int(vs[rowS]))
            let l = Link.Link(from: String(band.dropFirst(bandIn.count)), to: id, delta: d)
            n.in.append(Links.InCell(link: l))
            if !zero(vs[rowSelected]) {
                n.selected = l.name
            }
        }
        n.in = sortLinks(n.links()).map { Links.InCell(link: $0) }
        return n
    }

    public static func sortLinks(_ ls: [Link.Link]) -> [Link.Link] {
        ls.enumerated().sorted { a, b in
            if a.element.from != b.element.from { return a.element.from.utf8.lexicographicallyPrecedes(b.element.from.utf8) }
            if a.element.to != b.element.to { return a.element.to.utf8.lexicographicallyPrecedes(b.element.to.utf8) }
            return a.offset < b.offset
        }.map(\.element)
    }

    public static func readRef(_ nodeDir: URL) throws -> Links.Ref? {
        try readNode(nodePath(nodeDir))?.ref
    }

    public static func readIn(_ nodeDir: URL) throws -> (links: [Link.Link], selected: String) {
        let n = try readNode(nodePath(nodeDir)) ?? Links.Node()
        return (n.links(), n.selected)
    }

    public static func removeLinksTo(_ nodeDir: URL, from: String) throws {
        let path = nodePath(nodeDir)
        guard var n = try readNode(path) else { return }
        n.in.removeAll { $0.link.from == from }
        try writeNode(path, n)
    }
}
