import SwiftUI

@MainActor @Observable final class WaveModel {
    enum Mode: String, CaseIterable {
        case circles = "Circles"
        case wave = "Wave"
        case intensity = "Intensity"

        var shaderValue: Float {
            switch self {
            case .wave: 0
            case .intensity: 1
            case .circles: 2
            }
        }
    }

    var mode = Mode.circles
    var lambda = 3.5
    var phaseDegrees = 0.0
    var ratioPercent = 100.0
    var speed = 40.0
    var paused = false
    var size = CGSize.zero
    var sources: [CGPoint] = []
    @ObservationIgnored var t = 0.0

    var k: Double { 2 * .pi / lambda }
    var phi: Double { phaseDegrees * .pi / 180 }
    var ratio: Double { ratioPercent / 100 }

    func advance(_ dt: Double) {
        guard !paused else { return }
        t += min(0.05, dt) * speed * 0.625 * k
    }

    func fit(_ s: CGSize) {
        size = s
        if sources.isEmpty, s.width > 0 {
            sources = [CGPoint(x: s.width * 0.5 - 60, y: s.height * 0.6), CGPoint(x: s.width * 0.5 + 60, y: s.height * 0.6)]
        }
    }

    func hit(_ p: CGPoint) -> Int? {
        var best: Int?
        var bd = 20.0
        for (i, s) in sources.enumerated() {
            let d = hypot(s.x - p.x, s.y - p.y)
            if d < bd {
                bd = d
                best = i
            }
        }
        return best
    }

    func move(_ i: Int, to p: CGPoint) {
        sources[i] = CGPoint(x: min(max(p.x, 0), size.width), y: min(max(p.y, 0), size.height))
    }

    func screenIntensity(atX x: Double) -> Double {
        guard sources.count == 2 else { return 0 }
        let y = size.height - 1
        let r0 = hypot(x - sources[0].x, y - sources[0].y)
        let r1 = hypot(x - sources[1].x, y - sources[1].y)
        let a1 = ratio
        let norm = (1 + a1) == 0 ? 1 : 1 + a1
        return (1 + a1 * a1 + 2 * a1 * cos(k * (r1 - r0) + phi)) / (norm * norm)
    }
}
