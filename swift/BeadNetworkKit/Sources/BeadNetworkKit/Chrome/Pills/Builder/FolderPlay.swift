import Observation

extension Builder {
    struct FolderRun: Sendable, Hashable {
        var paths: [[Int]]
        var leaves: [[Int]]
        var i = 0
    }

    struct Play: Sendable, Hashable {
        var path: [Int]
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

extension Builder.Steps {
    func leavesUnder(_ p: [Int]) -> [[Int]] {
        leaves.filter { $0.count > p.count && Array($0.prefix(p.count)) == p }
    }

    func scaleAt(_ p: [Int]) -> Int {
        StepStore.Step(doc.step(full(p))?.file ?? Package.StepFile()).playScale
    }

    func showPlayed(_ p: [Int]) {
        if Array(p.dropLast()) == level, let last = p.last {
            shown = last
            closed = false
            readTree()
        }
    }
}

extension Builder.Model {
    func presses(_ p: [Int]) -> Int {
        pairsAt(p.last ?? 0, Array(p.dropLast())).map { steps.amountAt(p, StepStore.Edge(from: $0.from, to: $0.to)).presses }.max() ?? 0
    }

    func sendPress(_ p: [Int], _ j: Int) {
        for l in pairsAt(p.last ?? 0, Array(p.dropLast())) {
            let a = steps.amountAt(p, StepStore.Edge(from: l.from, to: l.to))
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
                sendAmount(l, d)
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
            return "■ step \(f.i + 1)/\(f.paths.count)"
        }

        func startRun(_ p: [Int], _ now: Int64) {
            model.steps.showPlayed(p)
            let scale = model.steps.scaleAt(p)
            play = Play(path: p, n: max(1, model.presses(p) * scale), scale: scale, at: now + 2)
        }

        func startFolder(_ now: Int64) {
            let paths = model.steps.leavesUnder(model.steps.level)
            guard let first = paths.first else { return }
            folder = FolderRun(paths: paths, leaves: model.steps.leaves)
            startRun(first, now)
        }

        func nextFolderStep(_ now: Int64) -> Bool {
            guard var f = folder, play == nil else { return false }
            f.i += 1
            if f.i >= f.paths.count {
                folder = nil
                return false
            }
            folder = f
            startRun(f.paths[f.i], now)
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
                model.sendPress(p.path, p.k / max(1, p.scale))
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
            if f.leaves != model.steps.leaves {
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
