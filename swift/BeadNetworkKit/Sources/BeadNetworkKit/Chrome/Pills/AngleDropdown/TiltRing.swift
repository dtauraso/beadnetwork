import SwiftUI

public enum TiltRing {
    public static let label = "Tilt ring"
    public static let latticeName = "Points per turn"
    public static let pointsMin: Int32 = 4
    public static let pointsMax: Int32 = 64
    public static let pointsStep: Int32 = 4
    public static let defaultPoints = polarindex.fullTurnPhiIdx

    @MainActor
    public static func load(_ live: Package.Live) -> Int32 {
        Int32(live.doc.scene.tiltPoints ?? Int(defaultPoints))
    }

    public static func valid(_ p: Int32) -> Bool {
        p >= pointsMin && p <= pointsMax && p % pointsStep == 0
    }

    @MainActor
    public static func set(_ live: Package.Live, _ p: Int32) -> Bool {
        guard valid(p) else {
            return false
        }
        live.edit { $0.scene.tiltPoints = Int(p) }
        return true
    }
}

struct TiltRingSection: View {
    let live: Package.Live

    var points: Int32 { TiltRing.load(live) }

    func step(_ by: Int32) {
        _ = TiltRing.set(live, points + by)
    }

    var body: some View {
        Section("\(TiltRing.label): \(TiltRing.latticeName.lowercased()) \(points)") {
            ControlGroup {
                Button("Fewer", systemImage: "minus") { step(-TiltRing.pointsStep) }
                    .disabled(points <= TiltRing.pointsMin)
                Button("More", systemImage: "plus") { step(TiltRing.pointsStep) }
                    .disabled(points >= TiltRing.pointsMax)
            }
            Text("steps of \(TiltRing.pointsStep), from \(TiltRing.pointsMin) to \(TiltRing.pointsMax)")
        }
    }
}
