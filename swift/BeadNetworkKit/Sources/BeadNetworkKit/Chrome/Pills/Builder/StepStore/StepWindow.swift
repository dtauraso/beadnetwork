import SwiftUI

extension Builder.Steps {
    struct Row: Hashable, Identifiable {
        let id: Int
        let depth: Int
    }

    private func below(_ row: Row) -> Row? {
        if isUnfolded(row.id) {
            return Row(id: r[row.id, Line.steps.first], depth: row.depth + 1)
        }
        var at = row.id, depth = row.depth
        while at != Records.root {
            let a = r[at, Line.steps.after]
            if a != 0 {
                return Row(id: a, depth: depth)
            }
            at = r.up(at)
            depth -= 1
        }
        return nil
    }

    private func above(_ s: Int) -> Int {
        var at = r[s, Line.steps.before]
        if at == 0 {
            return r.up(s) == Records.root ? 0 : r.up(s)
        }
        while isUnfolded(at) {
            at = r[at, Line.steps.last]
        }
        return at
    }

    private func start(_ s: Int) -> Row? {
        var at = s, seen = s, depth = 0
        while at != 0 && at != Records.root && r.kind(at) == .step {
            let up = r.up(at)
            depth += 1
            if up != Records.root && !isUnfolded(up) {
                seen = up
                depth = 0
            }
            at = up
        }
        if at == Records.root && s != Records.root {
            return Row(id: seen, depth: depth - 1)
        }
        let first = r[Records.root, Line.steps.first]
        return first == 0 ? nil : Row(id: first, depth: 0)
    }

    func rows(from s: Int, _ n: Int) -> [Row] {
        if finding {
            return r.hits(sought, from: s, n).map { Row(id: $0, depth: 0) }
        }
        var out: [Row] = [], at = start(s)
        while let row = at, out.count < n {
            out.append(row)
            at = below(row)
        }
        return out
    }

    func back(_ s: Int, _ n: Int) -> Int {
        if finding {
            return r.hits(sought, from: s, n + 1, on: false).last ?? 0
        }
        var at = s
        for _ in 0..<n {
            let a = above(at)
            if a == 0 {
                return 0
            }
            at = a
        }
        return at
    }
}

struct StepCard: View {
    let model: Builder.Model
    @State private var from = 0
    @State private var at: Int?
    @State private var more = false

    static let size = 240, edge = 60

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                StepList(model: model)
                StepRows(model: model, from: from, changed: center)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .padding(16)
        }
        .scrollPosition(id: $at, anchor: .top)
        .onScrollPhaseChange { _, p in
            if p == .idle {
                center()
            }
        }
        .onChange(of: model.steps.treeFind) { from = 0 }
        .onScrollGeometryChange(for: Bool.self) { g in
            g.contentSize.height - g.contentOffset.y - g.containerSize.height > 4
        } action: { _, m in
            more = m
        }
        .overlay(alignment: .bottom) {
            if more {
                Text("more steps — scroll ↓")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Card.label2)
                    .frame(maxWidth: .infinity, minHeight: 64, alignment: .bottom)
                    .padding(.bottom, 10)
                    .background(LinearGradient(colors: [Card.back.opacity(0), Card.back], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.6)))
                    .allowsHitTesting(false)
            }
        }
        .cardSurface()
    }

    func center() {
        let rows = model.steps.rows(from: from, Self.size)
        guard let i = rows.firstIndex(where: { $0.id == at }) else {
            return
        }
        if i < Self.edge || (i > Self.size - Self.edge && rows.count == Self.size) {
            from = model.steps.back(rows[i].id, Self.size / 2)
        }
    }
}

struct StepRows: View {
    let model: Builder.Model
    let from: Int
    let changed: () -> Void

    var body: some View {
        let rows = model.steps.rows(from: from, StepCard.size)
        LazyVStack(spacing: 0) {
            ForEach(rows) { row in
                VStack(spacing: 0) {
                    if row != rows.first {
                        Rectangle().fill(Card.sep).frame(height: 1).padding(.leading, 14)
                    }
                    StepRow(model: model, step: row.id, depth: row.depth)
                    if row.id == model.steps.top {
                        PlayRow(model: model)
                    }
                }
            }
        }
        .scrollTargetLayout()
        .onChange(of: rows) { changed() }
    }
}
