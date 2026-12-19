import Foundation

public enum polarindex {
    public static let fullTurnPhiIdx: Int32 = 24

    public struct SceneConstants: Sendable, Hashable {
        public var constantR: Double
        public var maxIndexPhi: Int
        public var maxIndexTheta: Int

        public init(constantR: Double = 0, maxIndexPhi: Int = 0, maxIndexTheta: Int = 0) {
            self.constantR = constantR
            self.maxIndexPhi = maxIndexPhi
            self.maxIndexTheta = maxIndexTheta
        }

        public var constantPhi: Double {
            maxIndexPhi == 0 ? 0 : 2 * .pi / Double(maxIndexPhi)
        }

        public var constantTheta: Double {
            maxIndexTheta == 0 ? 0 : 2 * .pi / Double(maxIndexTheta)
        }
    }

    public struct Index: Sendable, Hashable {
        public var phi: Int
        public var theta: Int
        public var r: Int

        public init(phi: Int = 0, theta: Int = 0, r: Int = 0) {
            self.phi = phi
            self.theta = theta
            self.r = r
        }
    }

    public struct PolarCounts: Sendable, Hashable {
        public var phi: Double
        public var theta: Double
        public var r: Double

        public init(phi: Double = 0, theta: Double = 0, r: Double = 0) {
            self.phi = phi
            self.theta = theta
            self.r = r
        }
    }

    public struct Offset: Sendable, Hashable {
        public var phi: Int
        public var theta: Int
        public var r: Int

        public init(phi: Int = 0, theta: Int = 0, r: Int = 0) {
            self.phi = phi
            self.theta = theta
            self.r = r
        }
    }

    public static func nearest(_ p: PolarCounts, _ sc: SceneConstants) -> Index {
        canonical(Index(phi: Int(p.phi.rounded()), theta: Int(p.theta.rounded()), r: Int(p.r.rounded())), sc)
    }

    public static func rest(_ p: PolarCounts) -> PolarCounts {
        PolarCounts(phi: p.phi - p.phi.rounded(), theta: p.theta - p.theta.rounded(), r: p.r - p.r.rounded())
    }

    public static func toPolarAt(_ o: Index, _ rest: PolarCounts, _ sc: SceneConstants) -> polar.Polar {
        polar.Polar(
            r: (Double(o.r) + rest.r) * sc.constantR,
            phi: (Double(o.phi) + rest.phi) * sc.constantPhi,
            theta: (Double(o.theta) + rest.theta) * sc.constantTheta
        )
    }

    public static func canonical(_ o: Index, _ sc: SceneConstants) -> Index {
        let turnPhi = sc.maxIndexPhi
        let turnTheta = sc.maxIndexTheta
        if turnPhi == 0 || turnTheta == 0 {
            return o
        }
        return Index(
            phi: ((o.phi % turnPhi) + turnPhi) % turnPhi,
            theta: ((o.theta % turnTheta) + turnTheta) % turnTheta,
            r: o.r
        )
    }

    public static func measureIndex(_ p: polar.Polar, _ sc: SceneConstants) -> Index {
        canonical(Index(
            phi: Int((p.phi / sc.constantPhi).rounded()),
            theta: Int((p.theta / sc.constantTheta).rounded()),
            r: Int((p.r / sc.constantR).rounded())
        ), sc)
    }

    public static func toPolar(_ o: Index, _ sc: SceneConstants) -> polar.Polar {
        polar.Polar(r: Double(o.r) * sc.constantR, phi: Double(o.phi) * sc.constantPhi, theta: Double(o.theta) * sc.constantTheta)
    }

    public static func compose(_ base: Index, _ off: Offset, _ sc: SceneConstants) -> Index {
        canonical(Index(phi: base.phi + off.phi, theta: base.theta + off.theta, r: base.r + off.r), sc)
    }

    public static func sum(_ a: Offset, _ b: Offset) -> Offset {
        Offset(phi: a.phi + b.phi, theta: a.theta + b.theta, r: a.r + b.r)
    }

    public static func delta(_ composed: Index, _ base: Index) -> Offset {
        Offset(phi: composed.phi - base.phi, theta: composed.theta - base.theta, r: composed.r - base.r)
    }

    public static func neg(_ o: Offset) -> Offset {
        Offset(phi: -o.phi, theta: -o.theta, r: -o.r)
    }
}
