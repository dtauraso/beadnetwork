import Foundation

extension Scenes {
    static let constantsDirName = "constants"

    static func constantsDir(_ root: URL) -> URL { root.appending(path: constantsDirName, directoryHint: .isDirectory) }

    public static func loadRho(_ root: URL) -> Double {
        Files.read(constantsDir(root).appending(path: "rho.bin"), as: Double.self) ?? 0
    }

    public static func loadSceneFrame(_ root: URL) throws -> polarindex.SceneConstants {
        let dir = constantsDir(root)
        let r = Files.read(dir.appending(path: "constant-r.bin"), as: Double.self)
        let phi = Files.read(dir.appending(path: "max-index-phi.bin"), as: Int.self)
        let theta = Files.read(dir.appending(path: "max-index-theta.bin"), as: Int.self)
        var missing: [String] = []
        if r == nil { missing.append("constant-r.bin") }
        if phi == nil { missing.append("max-index-phi.bin") }
        if theta == nil { missing.append("max-index-theta.bin") }
        guard let r, let phi, let theta else {
            throw SceneError(description: "loadTree: \(dir.path): missing [\(missing.joined(separator: " "))] — each scene constant is one file holding one value")
        }
        if r == 0 || phi <= 0 || theta <= 0 {
            throw SceneError(description: "loadTree: \(dir.path): constant-r is zero, or max-index-phi/max-index-theta is not a positive step count")
        }
        return polarindex.SceneConstants(constantR: r, maxIndexPhi: phi, maxIndexTheta: theta)
    }

    static func goV(_ d: Double) -> String {
        d.rounded() == d && abs(d) < 1e21 ? String(Int64(d)) : String(d)
    }

    public static func checkBeadGrid(_ root: URL, _ c: polarindex.SceneConstants) throws {
        let dir = constantsDir(root).path
        if c.maxIndexPhi % 2 != 0 || c.maxIndexTheta % 2 != 0 {
            throw SceneError(description: "loadTree: \(dir): maxIndexPhi=\(c.maxIndexPhi) maxIndexTheta=\(c.maxIndexTheta) must be EVEN — a half turn is maxIndex/2 steps, and an odd ring has no exact half")
        }
        if abs(c.constantR - lattice.slotR) > 1e-9 {
            throw SceneError(description: "loadTree: \(dir): constantR=\(goV(c.constantR)) is not lattice.SlotR=\(goV(lattice.slotR)) — one radial index IS one slot, the step a bead takes per wake, so the scene grid and the bead lattice are the same grid (a bead width is \(lattice.slotsPerBead) slots); a scene whose every node stores a float place (base/at-*.bin) is on its own frame and skips this")
        }
    }
}
