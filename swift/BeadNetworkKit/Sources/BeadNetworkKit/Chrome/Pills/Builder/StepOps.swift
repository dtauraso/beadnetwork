import Foundation

extension Builder {
    public enum TreeOp: Sendable {
        case add, inner, copy, drop, earlier, later
    }
}

extension Builder.Model {
    func treeOpen(_ s: Int) {
        if s == steps.shown {
            steps.closed.toggle()
        } else if s == steps.top {
            steps.closed = false
        } else if steps.crosses(s) {
            cross(to: s)
        } else {
            steps.open(s)
        }
    }

    func cross(to s: Int, _ change: @escaping @MainActor () throws -> Void = {}) {
        guard let reload = steps.reload else {
            steps.refused = "this scene cannot open another top step: it was opened with no tree root to reload from"
            return
        }
        let r = steps.r, t = r.top(s)
        steps.unmark()
        r[Records.root, Field.Step.open] = t
        if s != t {
            r[t, Field.Step.open] = s
        }
        reload(change)
    }

    func treeStepOp(_ op: Builder.TreeOp, _ s: Int) {
        let r = steps.r
        if steps.isTop(s) && op != .inner {
            topStepOp(op, s)
            return
        }
        if steps.crosses(s) {
            steps.refused = "\(steps.pathLabel(s)) is inside top step \(r.number(r.top(s))); open that one first"
            return
        }
        switch op {
        case .inner:
            if steps.path(s).count >= Self.depthCap {
                steps.refused = "\(steps.pathLabel(s)) is \(Self.depthCap) steps deep, and steps go no deeper"
                return
            }
            let new = r.addInner(s)
            if r[s, Line.steps.count] == 1 {
                r.each(s, .turns) { r.moveTurn($0, to: new) }
            }
            steps.setFold(s, true)
            steps.open(new)
        case .add:
            steps.open(r.addStep(after: s))
        case .copy:
            steps.open(r.copyStep(s))
        case .earlier, .later:
            steps.open(s)
            if !(op == .earlier ? r.earlier(s) : r.later(s)) {
                steps.refused = "step \(r.number(s)) is already the \(op == .earlier ? "first" : "last") step, so it stays"
                return
            }
        case .drop:
            let up = r.up(s)
            if r[up, Line.steps.count] > 1 {
                steps.open(s)
                drop(s)
            } else if up == steps.top {
                steps.refused = "step \(r.number(s)) is the only step, so it stays"
                return
            } else if r.isLeaf(s) {
                r.each(s, .turns) { r.moveTurn($0, to: up) }
                giveHeld(s, to: up)
                steps.open(up)
                r.dropStep(s)
            } else {
                steps.open(s)
                r.lift(s)
                giveHeld(up, to: s)
                r.dropStep(up)
            }
        }
        steps.shape += 1
    }

    static let depthCap = 32
    static let heldCap = 10

    func isFull(_ s: Int) -> Bool { s != r.top(s) && r[s, Line.held.count] >= Self.heldCap }

    func giveHeld(_ s: Int, to up: Int) {
        steps.r.each(s, .held) {
            steps.r.append($0, .held, to: isFull(up) ? steps.top : up)
            steps.redraw($0)
        }
    }

    func drop(_ s: Int) {
        let r = steps.r
        if steps.here(s) {
            let a = r[s, Line.steps.after]
            steps.open(a != 0 ? a : r[s, Line.steps.before])
        }
        forgetHeld(s)
        r.dropStep(s)
        steps.shape += 1
    }

    private func forgetHeld(_ s: Int) {
        steps.r.each(s, .held, stopPair)
        steps.r.each(s, .steps, forgetHeld)
    }

    func dropEmpty(_ s: Int) {
        let r = steps.r, up = r.up(s)
        if r.isLeaf(s), r[s, Line.turns.first] == 0, up != 0, r[up, Line.steps.count] > 1, !steps.isTop(s) {
            giveHeld(s, to: up)
            drop(s)
        }
    }

    private func topStepOp(_ op: Builder.TreeOp, _ s: Int) {
        let r = steps.r, n = r.number(s)
        switch op {
        case .earlier, .later:
            if !(op == .earlier ? r.earlier(s) : r.later(s)) {
                steps.refused = "step \(n) is already the \(op == .earlier ? "first" : "last") step, so it stays"
            }
        case .copy:
            _ = r.copyStep(s)
        case .add:
            _ = r.copyNetwork(s)
        case .drop:
            if r[Records.root, Line.steps.count] < 2 {
                steps.refused = "step \(n) is the only step, so it stays"
            } else if s == steps.top {
                let b = r[s, Line.steps.before]
                cross(to: b != 0 ? b : r[s, Line.steps.after]) { r.dropStep(s) }
            } else {
                r.dropStep(s)
            }
        case .inner:
            break
        }
        steps.shape += 1
    }
}
