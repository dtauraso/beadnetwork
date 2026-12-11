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

    static func incEdit(_ a: inout Amount, _ k: String, _ sign: Int, _ typed: Double?, _ name: String) -> String {
        let inc = a.inc[k]
        var v = inc + sign
        if let typed {
            if typed != typed.rounded(.towardZero) {
                return "\(name) nΔ \(Scenes.goV(typed)): not a whole number, so it stays at \(inc)"
            }
            v = Int(typed)
        }
        if k == Axis.r && v <= 0 {
            return "\(name) nΔr \(v): it must stay above 0, so it stays at \(inc)"
        }
        a.inc[k] = v
        return ""
    }
}

extension Builder.Model {
    public func amount(_ l: Link.Link) -> Builder.Amount { amountOf(stepShown, l) ?? Builder.Amount() }

    func edit(_ l: Link.Link, _ change: (inout Builder.Amount, String) -> String) -> Builder.Amount? {
        stopPlay()
        let step = stepShown
        guard var a = amountOf(step, l) else {
            refused = refuseStep(step)
            return nil
        }
        let r = change(&a, "step \(step) \(l.name)")
        if !r.isEmpty {
            refused = r
            return nil
        }
        steps.closed = false
        setAmount(stepPath(step), StepStore.Edge(from: l.from, to: l.to), a)
        return a
    }

    public func press(_ l: Link.Link, _ k: String, _ sign: Int) {
        guard let a = edit(l, { a, _ in
            a.step(k, sign)
            return ""
        }) else { return }
        let n = sign * a.inc[k]
        if n == 0 {
            return
        }
        var d = Axis.Ints()
        d[k] = n
        send(Links.Envelope(to: l.to, msg: .amount(Links.Amount(pair: l.name, d: d))))
    }

    public func increment(_ l: Link.Link, _ k: String, _ sign: Int, typed: Double? = nil) {
        _ = edit(l) { a, name in Builder.incEdit(&a, k, sign, typed, name) }
    }

    public func send(_ e: Links.Envelope) {
        scene.mesh.send(from: "", e)
        Task { await refresh() }
    }
}
