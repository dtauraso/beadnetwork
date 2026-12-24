import Foundation

enum Dispatch {
    static let kindPhiTheta = "PhiTheta"

    static func newNodeID(_ ids: [String]) -> String {
        String((ids.compactMap { Int($0) }.max() ?? 0) + 1)
    }

    static func refuseStructural(_ scene: URL, kind: String?) -> String? {
        let s = Scenes.scene(for: scene)
        if !s.editable { return "this scene does not take structural edits" }
        if let kind, !s.kinds.isEmpty, !s.kinds.contains(kind) { return "this scene does not take \(kind) nodes" }
        return nil
    }

    static func placed(_ at: Links.PolarCounts) -> Package.NodeFile {
        Package.NodeFile(kind: kindPhiTheta, at: Package.At(phi: at.phi, theta: at.theta, r: at.r))
    }
}
