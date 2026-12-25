import Foundation

extension Builder {
    public struct Amount: Sendable, Hashable {
        public var d = Axis.Ints()
        public var inc = Axis.Ints(phi: 1, theta: 1, r: 1)

        public mutating func step(_ k: String, _ sign: Int) { d[k] += sign * inc[k] }
    }

    public struct AxisLabel: Sendable, Hashable {
        public let label: String
        public let k: String
    }

    public static let axes = [AxisLabel(label: "φ", k: Axis.phi), AxisLabel(label: "θ", k: Axis.theta), AxisLabel(label: "r", k: Axis.r)]

    public static let notTurned = "not turned"

    public static func sum(_ d: Axis.Ints) -> String {
        let parts = axes.filter { d[$0.k] != 0 }.map { signed(d[$0.k]) + $0.label }
        return parts.isEmpty ? notTurned : parts.joined(separator: " ")
    }

    public static func signed(_ n: Int) -> String {
        n > 0 ? "+\(n)" : String(n).replacingOccurrences(of: "-", with: "−")
    }
}

extension Builder.Model {
    func increment(_ t: Int, _ k: String, _ sign: Int, typed: Double? = nil) {
        var a = r.amount(t)
        let inc = a.inc[k], name = "step \(r.number(r[t, Line.turns.owner])) \(r.ref(r[t, Line.uses.owner]).name)"
        var v = inc + sign
        if let typed {
            if !Builder.whole(typed) {
                steps.refused = "\(name) nΔ \(Scenes.goV(typed)): not a whole number, so it stays at \(inc)"
                return
            }
            v = Int(typed)
        }
        if k == Axis.r && v <= 0 {
            steps.refused = "\(name) nΔr \(v): it must stay above 0, so it stays at \(inc)"
            return
        }
        a.inc[k] = v
        r.setAmount(t, a)
    }

    func press(_ t: Int, _ k: String, _ sign: Int) {
        var a = r.amount(t)
        a.step(k, sign)
        r.setAmount(t, a)
        let n = sign * a.inc[k]
        if n != 0 {
            var d = Axis.Ints()
            d[k] = n
            sendAmount(r[t, Line.uses.owner], d)
        }
    }

    func pressAll(_ s: Int, _ k: String, _ sign: Int) {
        if !r.isLeaf(s) {
            steps.refused = "step \(r.number(s)) holds inner steps, so it holds no amounts of its own; open an inner step to change them"
            return
        }
        var h = r.head(s)
        if h.isOn(k) {
            h.lockAll[k] = sign
            r.setHead(s, h)
        }
        r.each(s, .turns) { press($0, k, sign) }
    }
}
