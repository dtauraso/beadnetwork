import Foundation

public enum EdgeGeom {
    public typealias Vec3 = Vectors.Vec3

    public static func stepCount(_ dist: Double, _ srcSteps: Int, _ dstSteps: Int) -> Int {
        let k = Int((dist / lattice.slotR).rounded())
        return max(k - srcSteps - dstSteps, 1)
    }

    public static func worldPos(_ center: Vec3, _ idx: polarindex.Index, _ sc: polarindex.SceneConstants) -> Vec3 {
        center.add(polar.polar2cart(polarindex.toPolarAt(idx, polarindex.PolarCounts(), sc)))
    }

    public struct Derived: Sendable, Hashable {
        public var segment: Vectors.Segment
        public var steps: Int
    }

    public static func derive(_ src: Vec3, _ srcKind: String, _ dst: Vec3, _ dstKind: String) -> Derived {
        let dir = dst.sub(src)
        let dist = dir.length()
        if dist < 1e-9 {
            return Derived(segment: Vectors.Segment(start: src, end: dst), steps: 1)
        }
        let unit = dir.normalize()
        let start = src.add(unit.scale(Geom.nodeTorusOuterR(srcKind)))
        let end = dst.sub(unit.scale(Geom.nodeTorusOuterR(dstKind)))
        return Derived(
            segment: Vectors.Segment(start: start, end: end),
            steps: stepCount(dist, Geom.nodeTorusSteps(srcKind), Geom.nodeTorusSteps(dstKind)))
    }
}
