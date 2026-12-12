import Foundation

public enum Orbit {
    public typealias Vec3 = Vectors.Vec3

    public static let ballMaxEyeFraction = 0.9
    public static let handholdRadiusRatio = 0.04
    public static let handholdMinRadius = 3.0

    public struct View: Sendable, Hashable {
        public var width: Double
        public var height: Double

        public init(width: Double, height: Double) {
            self.width = width
            self.height = height
        }
    }

    public static func ray(_ v: Camera.Viewpoint, _ view: View, _ x: Double, _ y: Double) -> Vec3 {
        let b = Camera.basisFromViewpoint(v.pos, v.up)
        return b.pole.scale(-Camera.focalPixels)
            .add(b.refX.scale(x - view.width / 2))
            .add(b.refY.scale(view.height / 2 - y))
            .normalize()
    }

    public static func ballPoint(_ v: Camera.Viewpoint, _ view: View, _ x: Double, _ y: Double, _ sphere: Startup.SceneSphere, keepToRim: Bool) -> (point: Vec3, onRim: Bool)? {
        guard sphere.radius > 0 else {
            return nil
        }
        let eye = Camera.eyeOf(v)
        let dir = ray(v, view, x, y)
        let toCentre = sphere.center.sub(eye)
        let r = min(sphere.radius, toCentre.length() * ballMaxEyeFraction)
        guard r > 0 else {
            return nil
        }
        let along = toCentre.dot(dir)
        let perp = max(0, toCentre.dot(toCentre) - along * along).squareRoot()
        let grip = max(r * handholdRadiusRatio, handholdMinRadius)
        if !keepToRim && perp < r - grip {
            return (eye.add(dir.scale(along - (r * r - perp * perp).squareRoot())), false)
        }
        let out = eye.add(dir.scale(along)).sub(sphere.center).normalize().scale(r).add(sphere.center)
        return (out, true)
    }

    public static func hitsAny(_ v: Camera.Viewpoint, _ view: View, _ x: Double, _ y: Double, _ centers: [Vec3], radius: Double) -> Bool {
        let eye = Camera.eyeOf(v)
        let dir = ray(v, view, x, y)
        return centers.contains { c in
            let to = c.sub(eye)
            let along = to.dot(dir)
            return along > 0 && to.dot(to) - along * along <= radius * radius
        }
    }

    public static func seedPivot(_ v: Camera.Viewpoint, _ pivot: Vec3) -> Camera.Viewpoint {
        let eye = Camera.eyeOf(v)
        let spoke = eye.sub(pivot)
        return Camera.Viewpoint(pivot: pivot, r: spoke.length(), pos: Camera.worldDirToAngles(spoke), up: v.up)
    }

    public static func ballArc(_ ball: Vec3, _ ballPrev: Vec3, _ centre: Vec3) -> (from: Camera.Dir, to: Camera.Dir)? {
        let prev = ballPrev.sub(centre)
        let curr = ball.sub(centre)
        if prev == .zero || curr == .zero {
            return nil
        }
        return (Camera.worldDirToAngles(curr), Camera.worldDirToAngles(prev))
    }

    public struct Press: Sendable {
        public let camera: Camera.Viewpoint
        public let base: Camera.Viewpoint
        public let view: View
        public let sphere: Startup.SceneSphere
        public let x: Double
        public let y: Double
        public let onRim: Bool
        public let locked: Bool

        public init?(_ v: Camera.Viewpoint, _ view: View, _ sphere: Startup.SceneSphere?, _ centers: [Vec3], _ x: Double, _ y: Double, onGrip: Bool = false) {
            guard let sphere, let hit = ballPoint(v, view, x, y, sphere, keepToRim: false) else {
                return nil
            }
            camera = v
            locked = hit.onRim || onGrip
            base = locked ? v : seedPivot(v, Camera.focusAhead(v, centers))
            self.view = view
            self.sphere = sphere
            self.x = x
            self.y = y
            onRim = hit.onRim
        }

        public func apply(_ x: Double, _ y: Double) -> Camera.Viewpoint? {
            guard let ball = ballPoint(camera, view, x, y, sphere, keepToRim: onRim),
                  let prev = ballPoint(camera, view, self.x, self.y, sphere, keepToRim: onRim),
                  let arc = ballArc(ball.point, prev.point, sphere.center) else {
                return nil
            }
            var v = base
            if locked {
                v.orbitLocked(base, arc.from, arc.to, sphere.center)
            } else {
                v.orbit(base, arc.from, arc.to, Camera.rotationScale(base, sphere.center, sphere.radius))
            }
            return v
        }
    }

    public static func pan(_ v: Camera.Viewpoint, _ view: View, _ dx: Double, _ dy: Double) -> Camera.Viewpoint {
        guard view.height > 0 else {
            return v
        }
        let fov = Camera.fovDegForHeight(view.height) * .pi / 180
        let worldPerPixel = 2 * v.r * tan(fov / 2) / view.height
        var out = v
        out.pan(Camera.panDisplacementPolar(v.pos, v.up, dx, dy, worldPerPixel))
        return out
    }

    public struct Pinch: Sendable {
        public let base: Camera.Viewpoint
        public let ray: Vec3
        public let distance: Double

        public init(_ v: Camera.Viewpoint, _ centers: [Vec3], toward node: Vec3? = nil) {
            base = v
            let eye = Camera.eyeOf(v)
            let toTarget = (node ?? Camera.regionFocus(v, centers)).sub(eye)
            distance = toTarget.length()
            ray = distance > 1e-9
                ? toTarget.scale(1 / distance)
                : Camera.anglesToWorldOffset(1, v.pos.phi, v.pos.theta).scale(-1)
        }

        public func apply(_ magnification: Double) -> Camera.Viewpoint {
            var v = base
            guard magnification > 0 else {
                return v
            }
            v.pan(ray.scale(distance * (1 - 1 / magnification)))
            return v
        }

        public func apply(_ magnification: Double, _ view: View, _ dx: Double, _ dy: Double) -> Camera.Viewpoint {
            Orbit.pan(apply(magnification), view, dx, dy)
        }
    }
}
