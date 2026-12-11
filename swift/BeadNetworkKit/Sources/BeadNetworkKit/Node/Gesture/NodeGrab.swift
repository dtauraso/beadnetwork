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

    public struct Target: Sendable {
        public let id: String
        public let center: Vec3
        public let radius: Double

        public init(id: String, center: Vec3, radius: Double) {
            self.id = id
            self.center = center
            self.radius = radius
        }
    }

    public static func hit(_ v: Camera.Viewpoint, _ view: Orbit.View, _ x: Double, _ y: Double, _ nodes: [Target]) -> Target? {
        let eye = Camera.eyeOf(v)
        let dir = Orbit.ray(v, view, x, y)
        var best: (n: Target, t: Double)?
        for n in nodes {
            let r = n.radius * (1 + Geom.nodeRingTubeRatio)
            let to = n.center.sub(eye)
            let along = to.dot(dir)
            let perp2 = to.dot(to) - along * along
            guard along > 0, perp2 <= r * r else { continue }
            let t = along - (r * r - perp2).squareRoot()
            if best == nil || t < best!.t {
                best = (n, t)
            }
        }
        return best?.n
    }

    public static func targets(_ nodes: [String: Block.NodeShown]) -> [Target] {
        nodes.map { Target(id: $0.key, center: $0.value.center, radius: $0.value.radius) }
    }

    public static func grab(_ v: Camera.Viewpoint, _ view: Orbit.View, _ x: Double, _ y: Double, _ nodes: [String: Block.NodeShown]) -> Held? {
        let eye = Camera.eyeOf(v)
        guard let b = hit(v, view, x, y, targets(nodes)) else {
            return nil
        }
        let normal = v.pivot.sub(eye).normalize()
        guard let hit = planePoint(v, view, x, y, b.center, normal) else {
            return nil
        }
        return Held(node: b.id, startCenter: b.center, normal: normal, grabOffset: b.center.sub(hit))
    }
}
