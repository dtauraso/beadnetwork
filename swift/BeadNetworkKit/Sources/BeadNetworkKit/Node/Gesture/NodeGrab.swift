import Foundation

public enum NodeGrab {
    public typealias Vec3 = Vectors.Vec3

    public struct Held: Sendable {
        public let node: String
        public let startCenter: Vec3
        public let normal: Vec3
        public let grabOffset: Vec3

        public func target(_ v: Camera.Viewpoint, _ view: Orbit.View, _ x: Double, _ y: Double) -> Vec3? {
            NodeGrab.planePoint(v, view, x, y, startCenter, normal).map { $0.add(grabOffset) }
        }
    }

    public static func planePoint(_ v: Camera.Viewpoint, _ view: Orbit.View, _ x: Double, _ y: Double, _ anchor: Vec3, _ normal: Vec3) -> Vec3? {
        let eye = Camera.eyeOf(v)
        let dir = Orbit.ray(v, view, x, y)
        let denom = dir.dot(normal)
        if abs(denom) < 1e-9 {
            return nil
        }
        let t = anchor.sub(eye).dot(normal) / denom
        return t > 0 ? eye.add(dir.scale(t)) : nil
    }

    public static func grab(_ v: Camera.Viewpoint, _ view: Orbit.View, _ x: Double, _ y: Double, _ nodes: [String: Block.NodeShown]) -> Held? {
        let eye = Camera.eyeOf(v)
        let dir = Orbit.ray(v, view, x, y)
        var best: (id: String, t: Double, center: Vec3)?
        for (id, n) in nodes {
            let r = n.radius * (1 + Geom.nodeRingTubeRatio)
            let to = n.center.sub(eye)
            let along = to.dot(dir)
            let perp2 = to.dot(to) - along * along
            guard along > 0, perp2 <= r * r else { continue }
            let t = along - (r * r - perp2).squareRoot()
            if best == nil || t < best!.t {
                best = (id, t, n.center)
            }
        }
        guard let b = best else {
            return nil
        }
        let normal = v.pivot.sub(eye).normalize()
        guard let hit = planePoint(v, view, x, y, b.center, normal) else {
            return nil
        }
        return Held(node: b.id, startCenter: b.center, normal: normal, grabOffset: b.center.sub(hit))
    }
}
