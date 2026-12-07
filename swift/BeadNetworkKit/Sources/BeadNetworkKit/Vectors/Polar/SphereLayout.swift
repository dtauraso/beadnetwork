extension polar {
    public struct SceneSphere: Sendable, Hashable {
        public var center: Vectors.Vec3
        public var radius: Double

        public init(center: Vectors.Vec3, radius: Double) {
            self.center = center
            self.radius = radius
        }
    }

    public static func contentSphereOf(_ centers: [String: Vectors.Vec3]) -> (center: Vectors.Vec3, radius: Double) {
        if centers.isEmpty {
            return (.zero, 100)
        }
        var lo = Vectors.Vec3(.infinity, .infinity, .infinity)
        var hi = Vectors.Vec3(-.infinity, -.infinity, -.infinity)
        for p in centers.values {
            if p.x.isInfinite || p.x.isNaN {
                continue
            }
            lo.x = Double.minimum(lo.x, p.x)
            hi.x = Double.maximum(hi.x, p.x)
            lo.y = Double.minimum(lo.y, p.y)
            hi.y = Double.maximum(hi.y, p.y)
            lo.z = Double.minimum(lo.z, p.z)
            hi.z = Double.maximum(hi.z, p.z)
        }
        let center = lo.add(hi).scale(0.5)
        var r = 0.0
        for p in centers.values {
            r = Double.maximum(r, p.sub(center).length())
        }
        return (center, Double.maximum(r * 1.1, 1))
    }

    public static func contentFitSceneSphere(_ centers: [String: Vectors.Vec3]) -> SceneSphere {
        let (c, r) = contentSphereOf(centers)
        return SceneSphere(center: c, radius: r)
    }
}
