import SwiftUI

struct OverlaysDock: View {
    let path: URL
    let scene: Scenes.Scene
    @Binding var flags: OverlayFlags.State

    static let perRow = 3
    static let both: [String: String] = ["ticks": "┼ both"]

    func set(_ names: [String], _ on: Bool) {
        var next = flags
        for n in names {
            next[n] = on
        }
        flags = OverlayFlags.forScene(next, scene)
        OverlayFlags.save(path, flags)
    }

    struct Cell: Identifiable {
        let id: String
        let label: String
        let flags: [String]
    }

    func cells(_ row: (name: String, flags: [String]), _ open: Set<String>) -> [Cell] {
        let shown = row.flags.filter(open.contains)
        var out = shown.map { Cell(id: $0, label: OverlayFlags.label($0), flags: [$0]) }
        if let both = Self.both[row.name], shown.count == row.flags.count {
            out.insert(Cell(id: row.name + ".both", label: both, flags: shown), at: 0)
        }
        return out
    }

    func cell(_ c: Cell, dim: Bool) -> some View {
        let on = c.flags.allSatisfy { flags[$0] }
        return Button(c.label) { set(c.flags, !on) }
            .buttonStyle(SheetCell(on: on, dim: dim))
    }

    var body: some View {
        let open = Set(OverlayFlags.toggleable(scene))
        let active = flags[OverlayFlags.key]
        ScrollView {
            SheetGroup(title: "overlays — what's drawn over the diagram") {
                Grid(alignment: .leading, horizontalSpacing: 6, verticalSpacing: 6) {
                    GridRow {
                        Button(active ? "overlays on" : "overlays off") { set([OverlayFlags.key], !active) }
                            .buttonStyle(SheetCell(on: active))
                            .gridCellColumns(2)
                            .gridCellAnchor(.leading)
                    }
                    ForEach(OverlayFlags.dockRows.filter { $0.flags != [OverlayFlags.key] }, id: \.name) { row in
                        let cs = cells(row, open)
                        let chunks = stride(from: 0, to: cs.count, by: Self.perRow).map { Array(cs[$0..<min($0 + Self.perRow, cs.count)]) }
                        ForEach(chunks.indices, id: \.self) { i in
                            GridRow {
                                Text(i == 0 ? row.name : "")
                                    .font(.system(size: Board.px, weight: .medium))
                                    .foregroundStyle(Board.ink)
                                HStack(spacing: 6) {
                                    ForEach(chunks[i]) { c in
                                        cell(c, dim: !active)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
