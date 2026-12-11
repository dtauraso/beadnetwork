import Foundation

public enum Camera {
    public typealias Vec3 = Vectors.Vec3

    public struct Dir: Sendable, Hashable {
        public var phi: Double
        public var theta: Double

        public init(phi: Double, theta: Double) {
            self.phi = phi
            self.theta = theta
        }
    }

    public struct Rot: Sendable, Hashable {
        public var axis: Dir
        public var angle: Double
    }

    public struct CamBasis: Sendable, Hashable {
        public var refX: Vec3
        public var refY: Vec3
        public var pole: Vec3
    }

    public static func anglesToWorldOffset(_ r: Double, _ phi: Double, _ theta: Double) -> Vec3 {
        polar.polar2cart(polar.Polar(r: r, phi: phi, theta: theta))
    }

    public static func worldDirToAngles(_ v: Vec3) -> Dir {
        let p = polar.cart2polar(v)
        return Dir(phi: p.phi, theta: p.theta)
    }

    static func dirToVec(_ d: Dir) -> Vec3 {
        anglesToWorldOffset(1, d.phi, d.theta)
    }

    public static func basisFromViewpoint(_ pos: Dir, _ up: Dir) -> CamBasis {
        let pole = anglesToWorldOffset(1, pos.phi, pos.theta)
        let upWorld = anglesToWorldOffset(1, up.phi, up.theta).normalize()
        let refX = upWorld.cross(pole).normalize()
        let refY = pole.cross(refX)
        return CamBasis(refX: refX, refY: refY, pole: pole)
    }

    public static func eyeOf(_ v: Viewpoint) -> Vec3 {
        v.pivot.add(anglesToWorldOffset(v.r, v.pos.phi, v.pos.theta))
    }

    static func rotateVecAbout(_ v: Vec3, _ k: Vec3, _ angle: Double) -> Vec3 {
        let c = cos(angle), s = sin(angle)
        return v.scale(c)
            .add(k.cross(v).scale(s))
            .add(k.scale(k.dot(v) * (1 - c)))
    }

    public static func angleAboutAxis(_ from: Dir, _ to: Dir, _ axis: Dir) -> Double {
        let av = dirToVec(axis)
        let fv = dirToVec(from), tv = dirToVec(to)
        let fp = fv.sub(av.scale(av.dot(fv)))
        let tp = tv.sub(av.scale(av.dot(tv)))
        return atan2(av.dot(fp.cross(tp)), fp.dot(tp))
    }

    public static func rotateDir(_ p: Dir, _ axis: Dir, _ angle: Double) -> Dir {
        worldDirToAngles(rotateVecAbout(dirToVec(p), dirToVec(axis), angle))
    }

    public static func arcBetween(_ from: Dir, _ to: Dir) -> Rot {
        let fv = dirToVec(from), tv = dirToVec(to)
        let cross = fv.cross(tv)
        let dot = fv.dot(tv)
        if cross.length() < 1e-12 {
            if dot >= 0 {
                return Rot(axis: from, angle: 0)
            }
            return Rot(axis: worldDirToAngles(anyPerpendicularTo(fv)), angle: .pi)
        }
        return Rot(axis: worldDirToAngles(cross), angle: atan2(cross.length(), dot))
    }

    static func anyPerpendicularTo(_ v: Vec3) -> Vec3 {
        let away = abs(v.x) > 0.9 ? Vec3(0, 1, 0) : Vec3(1, 0, 0)
        return v.cross(away).normalize()
    }

    public static let focalPixels = 965.0
    public static let referenceFovDeg = 50.0

    public static func fovDegForHeight(_ heightPx: Double) -> Double {
        if !(heightPx > 0) {
            return referenceFovDeg
        }
        return 2 * atan(heightPx / (2 * focalPixels)) * 180 / .pi
    }

    public static func planeSlide(_ b: CamBasis, _ r: Double, _ angle: Double, _ worldPerPixel: Double) -> Vec3 {
        b.refX.scale(r * cos(angle) * worldPerPixel)
            .add(b.refY.scale(r * sin(angle) * worldPerPixel))
    }

    public static func deltaToPolar(_ dx: Double, _ dy: Double) -> (r: Double, angle: Double) {
        (hypot(dx, dy), atan2(dy, dx))
    }

    public static func panDisplacementPolar(_ pos: Dir, _ up: Dir, _ dx: Double, _ dy: Double, _ worldPerPixel: Double) -> Vec3 {
        let (r, angle) = deltaToPolar(dx, -dy)
        return planeSlide(basisFromViewpoint(pos, up), r, angle, worldPerPixel)
    }
}
