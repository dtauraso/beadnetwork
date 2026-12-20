import SwiftUI

extension NetGraph {
    static let gap: CGFloat = 2 * rad + 16
    static let rounds = 120

    static let margin = Double(rad + 4)
    static let shortest: CGFloat = 120
    static let tallest: CGFloat = 360

    static func span(_ ns: [(Double, Double)]) -> (minX: Double, maxX: Double, minY: Double, maxY: Double) {
        guard let f = ns.first else {
            return (0, 0, 0, 0)
        }
        var (minX, maxX, minY, maxY) = (f.0, f.0, f.1, f.1)
        for n in ns {
            minX = min(minX, n.0)
            maxX = max(maxX, n.0)
            minY = min(minY, n.1)
            maxY = max(maxY, n.1)
        }
        return (minX, maxX, minY, maxY)
    }

    static func height(_ ns: [(Double, Double)], _ width: CGFloat) -> CGFloat {
        let b = span(ns)
        let iw = max(1, width - 2 * margin)
        let w = b.maxX - b.minX, h = b.maxY - b.minY
        let inner = w > 1e-6 ? iw * h / w : (h > 1e-6 ? tallest : 0)
        return min(tallest, max(shortest, inner + 2 * margin))
    }

    static func spots(_ ns: [(Double, Double)], _ size: CGSize) -> [CGPoint] {
        if ns.isEmpty {
            return []
        }
        let b = span(ns), m = margin
        let iw = max(1, size.width - 2 * m), ih = max(1, size.height - 2 * m)
        let w = b.maxX - b.minX, h = b.maxY - b.minY
        var s = Double.infinity
        if w > 1e-6 {
            s = iw / w
        }
        if h > 1e-6 {
            s = min(s, ih / h)
        }
        if s.isInfinite {
            s = 0
        }
        let cx = (b.minX + b.maxX) / 2, cy = (b.minY + b.maxY) / 2
        let mx = size.width / 2, my = size.height / 2
        let at = ns.map { CGPoint(x: mx + ($0.0 - cx) * s, y: my - ($0.1 - cy) * s) }
        return spread(at, CGRect(x: m, y: m, width: iw, height: ih))
    }

    static func spread(_ start: [CGPoint], _ box: CGRect) -> [CGPoint] {
        var at = start
        for _ in 0..<rounds {
            var moved = false
            for i in at.indices {
                for j in at.indices where j > i {
                    var dx = at[j].x - at[i].x, dy = at[j].y - at[i].y
                    var d = hypot(dx, dy)
                    if d >= gap {
                        continue
                    }
                    if d < 1e-3 {
                        let a = Double(j) * 2.39996
                        (dx, dy, d) = (cos(a), sin(a), 1)
                    }
                    let push = (gap - d) / 2 / d
                    at[i].x -= dx * push
                    at[i].y -= dy * push
                    at[j].x += dx * push
                    at[j].y += dy * push
                    moved = true
                }
            }
            for i in at.indices {
                at[i].x = min(max(at[i].x, box.minX), box.maxX)
                at[i].y = min(max(at[i].y, box.minY), box.maxY)
            }
            if !moved {
                break
            }
        }
        return at
    }
}
