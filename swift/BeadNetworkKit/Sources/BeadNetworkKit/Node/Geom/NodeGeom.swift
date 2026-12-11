import Foundation

public enum Geom {
    public static let nodeRadiusDivisor = 4.0
    public static let nodeRingTubeRatio = 0.08

    public static let kindDims: [String: (width: Double, height: Double)] = [
        "Input": (80, 60),
        "PhiTheta": (70, 60),
        "Pulse": (90, 60),
        "PulseLeft": (90, 60),
        "PulseRight": (90, 60),
        "SelectLeft": (80, 60),
        "SelectRight": (80, 60),
        "Time": (90, 60),
        "TimeEnd": (60, 60),
        "TimeStart": (90, 60),
    ]

    public static func kindWidthHeight(_ kind: String) -> (Double, Double) {
        kindDims[kind].map { ($0.width, $0.height) } ?? (110, 60)
    }

    public static func bareNodeRadius(_ kind: String) -> Double {
        let (w, h) = kindWidthHeight(kind)
        return min(w, h) / nodeRadiusDivisor
    }

    public static func nodeTorusSteps(_ kind: String) -> Int {
        Int((bareNodeRadius(kind) * (1 + nodeRingTubeRatio) / lattice.slotR).rounded())
    }

    public static func nodeTorusOuterR(_ kind: String) -> Double {
        Double(nodeTorusSteps(kind)) * lattice.slotR
    }

    public static func nodeRadius(_ kind: String) -> Double {
        nodeTorusOuterR(kind) / (1 + nodeRingTubeRatio)
    }
}
