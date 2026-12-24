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
    let path: URL

    @State private var points: Int32 = 0

    func step(_ by: Int32) {
        let next = points + by
        if TiltRing.valid(next), (try? Package.editScene(path) { $0.tiltPoints = Int(next) }) != nil {
            points = next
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
        .onAppear {
            let f = try? Package.get(path.appending(path: Package.fileScene), as: Package.SceneFile.self)
            points = Int32(f?.tiltPoints ?? Int(TiltRing.defaultPoints))
        }
    }
}
