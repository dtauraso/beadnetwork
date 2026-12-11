import SwiftUI

public enum FitButton {
    typealias Vec3 = Vectors.Vec3
    public static let label = "⌂"

    static func fitDistance(fovDeg: Double, aspect: Double, width: Double, height: Double) -> Double {
        let halfTan = tan(fovDeg * .pi / 180 / 2)
        return max(height / 2, width / 2 / aspect) / halfTan
    }

    static func homeFitPose(_ bodies: [(center: Vec3, radius: Double)], fovDeg: Double, aspect: Double) -> Camera.Viewpoint? {
        guard !bodies.isEmpty else {
            return nil
        }
        var lo = Vec3(.infinity, .infinity, .infinity)
        var hi = Vec3(-.infinity, -.infinity, -.infinity)
        for b in bodies {
            lo = Vec3(min(lo.x, b.center.x - b.radius), min(lo.y, b.center.y - b.radius), min(lo.z, b.center.z - b.radius))
            hi = Vec3(max(hi.x, b.center.x + b.radius), max(hi.y, b.center.y + b.radius), max(hi.z, b.center.z + b.radius))
        }
        let center = Vec3((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, (lo.z + hi.z) / 2)
        let dist = fitDistance(fovDeg: fovDeg, aspect: aspect, width: hi.x - lo.x, height: hi.y - lo.y) + (hi.z - lo.z) / 2
        return Camera.Viewpoint(
            pivot: center,
            r: dist * 1.2,
            pos: Camera.worldDirToAngles(Vec3(0, 0, 1)),
            up: Camera.worldDirToAngles(Vec3(0, 1, 0))
        )
    }

    static func home(_ bodies: [(center: Vec3, radius: Double)], size: CGSize) -> Camera.Viewpoint? {
        guard size.width > 0, size.height > 0 else {
            return nil
        }
        return homeFitPose(bodies, fovDeg: Camera.fovDegForHeight(Double(size.height)), aspect: Double(size.width / size.height))
    }

    struct Chip: View {
        let action: () -> Void

        var body: some View {
            Button(FitButton.label, action: action)
                .font(.title3)
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
        }
    }
}
