import Foundation

extension Camera {
    public static let viewpointMinDist = 5.0
    public static let defaultViewpointR = 500.0

    public struct Viewpoint: Sendable, Hashable {
        public var pivot: Vec3
        public var r: Double
        public var pos: Dir
        public var up: Dir

        public init(pivot: Vec3, r: Double, pos: Dir, up: Dir) {
            self.pivot = pivot
            self.r = r
            self.pos = pos
            self.up = up
        }

        public static let initial = Viewpoint(
            pivot: .zero,
            r: defaultViewpointR,
            pos: Dir(phi: .pi / 2, theta: .pi / 2),
            up: Dir(phi: 0, theta: 0)
        )

        public mutating func rotate(_ rt: Rot) {
            pos = rotateDir(pos, rt.axis, rt.angle)
            up = rotateDir(up, rt.axis, rt.angle)
        }

        public mutating func orbit(_ base: Viewpoint, _ from: Dir, _ to: Dir, _ scale: Double) {
            var rt = arcBetween(from, to)
            rt.angle *= scale
            self = base
            rotate(rt)
        }

        public mutating func orbitLocked(_ base: Viewpoint, _ from: Dir, _ to: Dir, _ centre: Vec3) {
            self = base
            let eye = eyeOf(base)
            let spoke = eye.sub(centre)
            if spoke.length() < 1e-9 {
                rotate(Rot(axis: base.pos, angle: angleAboutAxis(from, to, base.pos)))
                return
            }
            let axis = worldDirToAngles(spoke)
            let angle = angleAboutAxis(from, to, axis)
            let k = dirToVec(axis)
            let pivot = centre.add(rotateVecAbout(base.pivot.sub(centre), k, angle))
            let spokeToPivot = eye.sub(pivot)
            self.pivot = pivot
            r = spokeToPivot.length()
            pos = worldDirToAngles(spokeToPivot)
            up = rotateDir(base.up, axis, angle)
        }

        public mutating func zoom(_ factor: Double) {
            r = max(r * factor, viewpointMinDist)
        }

        public mutating func pan(_ delta: Vec3) {
            pivot = pivot.add(delta)
        }
    }

    public static let gestureFocusMin = 10.0
    public static let gestureZoomBase = 1.01
    public static let rotationUnitEyeRadii = 4.0
    public static let rotationInsideBoost = 4.0
    public static let rotationMaxScale = 240.0

    public static func rotationScale(_ v: Viewpoint, _ sphereCentre: Vec3, _ sphereRadius: Double) -> Double {
        if sphereRadius <= 0 {
            return 1
        }
        let eyeDist = max(eyeOf(v).sub(sphereCentre).length(), gestureFocusMin)
        var scale = rotationUnitEyeRadii * sphereRadius / eyeDist
        if eyeDist < sphereRadius {
            scale *= rotationInsideBoost
        }
        return min(scale, rotationMaxScale)
    }

    public static func focusAhead(_ v: Viewpoint, _ centers: some Sequence<Vec3>) -> Vec3 {
        let eye = eyeOf(v)
        let forward = anglesToWorldOffset(1, v.pos.phi, v.pos.theta).scale(-1)
        var bestCos = -2.0
        var depth: Double?
        for p in centers {
            let d = p.sub(eye)
            let dl = d.length()
            if dl < 1e-9 {
                continue
            }
            let cosAng = forward.dot(d) / dl
            if cosAng <= 0 {
                continue
            }
            if cosAng > bestCos {
                bestCos = cosAng
                depth = forward.dot(d)
            }
        }
        guard let depth else {
            return eye.add(forward.scale(gestureFocusMin))
        }
        return eye.add(forward.scale(max(depth, gestureFocusMin)))
    }

    public static func regionFocus(_ v: Viewpoint, _ centers: some Sequence<Vec3>) -> Vec3 {
        let eye = eyeOf(v)
        let forward = anglesToWorldOffset(1, v.pos.phi, v.pos.theta).scale(-1)
        var zNear = Double.infinity
        for p in centers {
            let depth = forward.dot(p.sub(eye))
            if depth.isNaN || depth.isInfinite {
                continue
            }
            zNear = min(zNear, depth)
        }
        if zNear == .infinity {
            return eye.add(forward.scale(gestureFocusMin))
        }
        return eye.add(forward.scale(max(zNear, gestureFocusMin)))
    }
}
