import SwiftUI

extension NetGraph {
    static let gap: CGFloat = 2 * rad + 16
    static let rounds = 120

    static func spots(_ ns: [(Double, Double)], _ size: CGSize) -> [CGPoint] {
        guard let f = ns.first else {
            return []
        }
        var (minX, maxX, minY, maxY) = (f.0, f.0, f.1, f.1)
        for n in ns {
            minX = min(minX, n.0)
            maxX = max(maxX, n.0)
            minY = min(minY, n.1)
            maxY = max(maxY, n.1)
        }
        let m = Double(rad + 4)
        let iw = max(1, size.width - 2 * m), ih = max(1, size.height - 2 * m)
        let u = { (v: Double, lo: Double, hi: Double) in hi - lo > 1e-6 ? (v - lo) / (hi - lo) : 0.5 }
        let at = ns.map { CGPoint(x: m + u($0.0, minX, maxX) * iw, y: m + (1 - u($0.1, minY, maxY)) * ih) }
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
