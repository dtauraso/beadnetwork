import SwiftUI

public enum TiltRing {
    public static let label = "Tilt ring"
    public static let latticeName = "Points per turn"
    public static let pointsMin: Int32 = 4
    public static let pointsMax: Int32 = 64
    public static let pointsStep: Int32 = 4
    public static let defaultPoints = polarindex.fullTurnPhiIdx

    public static func path(_ root: URL) -> URL { Scenes.viewFilePath(root, "lattice.bin") }

    public static func load(_ root: URL) -> Int32 {
        Int32(Scalar.load(path(root), Int(defaultPoints), Int(Int32.min)))
    }

    public static func valid(_ p: Int32) -> Bool {
        p >= pointsMin && p <= pointsMax && p % pointsStep == 0
    }

    public static func set(_ root: URL, _ p: Int32) -> Bool {
        guard valid(p) else {
            return false
        }
        do {
            try Scalar.write(path(root), p)
        } catch {
            Files.log.error("tilt ring: \(path(root).path, privacy: .public): \(error, privacy: .public)")
            return false
        }
        return true
    }
}

struct TiltRingSection: View {
    let path: URL
    @State private var points: Int32

    init(path: URL) {
        self.path = path
        _points = State(initialValue: TiltRing.load(path))
    }

    func step(_ by: Int32) {
        let next = points + by
        if TiltRing.set(path, next) {
            points = next
        }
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
