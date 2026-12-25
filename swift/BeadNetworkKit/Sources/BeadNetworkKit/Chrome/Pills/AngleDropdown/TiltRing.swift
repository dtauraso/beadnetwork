import SwiftUI

public enum TiltRing {
    public static let label = "Tilt ring"
    public static let latticeName = "Points per turn"
    public static let pointsMin: Int32 = 4
    public static let pointsMax: Int32 = 64
    public static let pointsStep: Int32 = 4
    public static let defaultPoints = polarindex.fullTurnPhiIdx

    @MainActor
    public static func load(_ scene: URL) -> Int32 {
        let f = try? RingFiles.get(RingFiles.sceneFile(scene), as: RingFiles.SceneFile.self)
        return Int32(f?.tiltPoints ?? Int(defaultPoints))
    }

    public static func valid(_ p: Int32) -> Bool {
        p >= pointsMin && p <= pointsMax && p % pointsStep == 0
    }

    @MainActor
    public static func set(_ scene: URL, _ p: Int32) -> Bool {
        valid(p) && (try? RingFiles.editScene(scene) { $0.tiltPoints = Int(p) }) != nil
    }
}

struct TiltRingSection: View {
    let records: Records

    var points: Int32 {
        let v = records[Records.root, Field.Frame.tilt]
        return v == 0 ? TiltRing.defaultPoints : Int32(v)
    }

    func step(_ by: Int32) {
        if TiltRing.valid(points + by) {
            records[Records.root, Field.Frame.tilt] = Int(points + by)
        }
    }

    var body: some View {
        SheetGroup(title: "tilt ring") {
            HStack(spacing: 6) {
                HStack {
                    Text(TiltRing.latticeName).foregroundStyle(Board.mute)
                    Spacer(minLength: 12)
                    Text("\(points)").monospacedDigit().foregroundStyle(Board.ink)
                }
                .font(.system(size: Board.px, weight: .medium))
                .padding(.horizontal, 6)
                .frame(width: 170)
                .frame(minHeight: Board.rowH)
                .boardBox()
                Button("−") { step(-TiltRing.pointsStep) }
                    .buttonStyle(SheetCell())
                    .disabled(points <= TiltRing.pointsMin)
                Button("+") { step(TiltRing.pointsStep) }
                    .buttonStyle(SheetCell())
                    .disabled(points >= TiltRing.pointsMax)
                Text("steps of \(TiltRing.pointsStep), from \(TiltRing.pointsMin) to \(TiltRing.pointsMax)")
                    .font(.system(size: Board.px, weight: .medium))
                    .foregroundStyle(Board.ink)
            }
        }
    }
}
