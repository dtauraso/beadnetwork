import Foundation

public enum Store {
    public static let fileNode = "node.bin"
    static let nodeMagic = "NODE"
    static let nodeVersion: UInt32 = 2
    static let bandNode = "node"
    static let bandIn = "in "
    static let rowPresent = "present"
    static let rowSelected = "selected"
    public static let rowDeltaPhi = "φ Δ tick"
    public static let rowDeltaR = "r Δ tick"
    static let rowDeltaTheta = "θ Δ tick"
    static let rowS = "s"

    enum Cell: Sendable, Hashable {
        case int(Int64)
        case float(Double)
    }

    struct Row: Sendable, Hashable {
        var band: String
        var name: String
        var cell: Cell
    }

    public static func nodePath(_ nodeDir: URL) -> URL { nodeDir.appending(path: fileNode) }

    static func rows(_ n: Links.Node) -> [Row] {
        func int(_ band: String, _ name: String, _ v: Int) -> Row { Row(band: band, name: name, cell: .int(Int64(v))) }
        var rows = [int(bandNode, "ref Δφ", n.ref.phi), int(bandNode, "ref Δθ", n.ref.theta), int(bandNode, "ref s", n.ref.s)]
        var seen = Set<String>()
        for from in n.in.map(\.link.from) where seen.insert(from).inserted {
            guard let l = n.inFrom(from)?.link else { continue }
            let band = bandIn + from
            rows += [int(band, rowPresent, 1), int(band, rowS, l.delta.s), int(band, rowDeltaPhi, l.delta.phi),
                     int(band, rowDeltaTheta, l.delta.theta), int(band, rowDeltaR, l.delta.r),
                     int(band, rowSelected, l.name == n.selected ? 1 : 0)]
        }
        return rows
    }

    static func put(_ w: inout Files.ByteWriter, _ r: Row) {
        w.str(r.band)
        w.str(r.name)
        switch r.cell {
        case .int(let v):
            w.int(UInt8(1))
            w.int(v)
        case .float(let v):
            w.int(UInt8(0))
            w.double(v)
        }
    }

    public static func writeNode(_ url: URL, _ n: Links.Node) throws {
        var w = Files.ByteWriter()
        w.raw(nodeMagic)
        w.int(nodeVersion)
        w.str(n.id)
        let rows = rows(n)
        w.int(UInt32(rows.count))
        for r in rows {
            put(&w, r)
        }
        try Files.writeIfChanged(url, w.data)
    }
}
