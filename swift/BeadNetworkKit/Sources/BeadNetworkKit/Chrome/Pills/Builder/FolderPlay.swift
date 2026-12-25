import Observation

extension Builder {
    struct FolderRun: Sendable, Hashable {
        var steps: [Int]
        var shape: Int
        var i = 0
    }

    struct Play: Sendable, Hashable {
        var step: Int
        var k = 0
        var n: Int
        var scale: Int
        var at: Int64
    }
}

extension Builder.Amount {
    var presses: Int {
        Builder.axes.map { a in
            let d = abs(Double(self.d[a.k])), inc = Double(max(1, self.inc[a.k]))
            return Int((d / inc).rounded(.up))
        }.max() ?? 0
    }
}

extension Builder.Model {
    func presses(_ s: Int) -> Int {
        var most = 0
        r.each(s, .turns) { most = max(most, r.amount($0).presses) }
        return most
    }

    func sendPress(_ s: Int, _ j: Int) {
        r.each(s, .turns) { t in
            let a = r.amount(t)
            var d = Axis.Ints()
            var any = false
            for ax in Builder.axes {
                let total = a.d[ax.k], inc = max(1, a.inc[ax.k])
                let done = j * inc
                guard done < abs(total) else { continue }
                d[ax.k] = (total < 0 ? -1 : 1) * min(inc, abs(total) - done)
                any = true
            }
            if any {
                sendAmount(r[t, Line.uses.owner], d)
            }
        }
    }
}

extension Builder {
    @MainActor
    @Observable
    final class Player {
        let model: Model
        var folder: FolderRun?
        var play: Play?
        var now: Int64 = 0

        init(_ model: Model) {
            self.model = model
        }

        var folderLabel: String {
            guard let f = folder else { return "▶ play" }
            return "■ step \(f.i + 1)/\(f.steps.count)"
        }

        func startRun(_ s: Int, _ now: Int64) {
            let steps = model.steps
            if model.r.up(s) == steps.level {
                steps.open(s)
            }
            let scale = model.r.head(s).playScale
            play = Play(step: s, n: max(1, model.presses(s) * scale), scale: scale, at: now + 2)
        }

        func startFolder(_ now: Int64) {
            let all = model.steps.leaves(model.steps.level)
            guard let first = all.first else { return }
            folder = FolderRun(steps: all, shape: model.steps.shape)
            startRun(first, now)
        }

        func nextFolderStep(_ now: Int64) -> Bool {
            guard var f = folder, play == nil else { return false }
            f.i += 1
            if f.i >= f.steps.count {
                folder = nil
                return false
            }
            folder = f
            startRun(f.steps[f.i], now)
            return true
        }

        @discardableResult
        func stop() -> Bool {
            let was = folder != nil
            folder = nil
            play = nil
            return was
        }

        func playTick(_ now: Int64) -> Bool {
            guard var p = play, now >= p.at else { return false }
            if p.k % max(1, p.scale) == 0 {
                model.sendPress(p.step, p.k / max(1, p.scale))
            }
            p.at = now + 1
            p.k += 1
            play = p.k >= p.n ? nil : p
            return true
        }

        func pulse(_ p: clock.Pulse) {
            let t = p.humanTick(model.tickMs)
            if t != now {
                now = t
            }
            guard let f = folder else { return }
            if f.shape != model.steps.shape {
                stop()
                return
            }
            _ = nextFolderStep(now) || playTick(now)
        }

        func folderPlay() {
            if !stop() {
                startFolder(now)
            }
        }
    }
}
