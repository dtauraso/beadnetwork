import Foundation

extension Builder {
    public struct FolderRun: Sendable, Hashable {
        public var paths: [[Int]]
        public var i = 0
    }

    public struct Play: Sendable, Hashable {
        public var path: [Int]
        public var k = 0
        public var n: Int
        public var scale: Int
        public var at: Int64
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
    public var folderLabel: String {
        guard let f = folder else { return "▶" }
        return "■ step \(f.i + 1)/\(f.paths.count)"
    }

    func leavesUnder(_ p: [Int]) -> [[Int]] {
        leaves.filter { $0.count > p.count && Array($0.prefix(p.count)) == p }
    }

    func presses(_ p: [Int]) -> Int {
        links.map { amountAt(p, StepStore.Edge(from: $0.from, to: $0.to)).presses }.max() ?? 0
    }

    func scaleAt(_ p: [Int]) -> Int {
        if StepStore.levelOf(Array(p.dropLast())) == steps.disk.level, let last = p.last {
            return steps.disk.headOf(last).playScale
        }
        return stepDir(p).map { StepStore.readStep($0).playScale } ?? 1
    }

    func startRun(_ p: [Int], _ now: Int64) {
        if StepStore.levelOf(Array(p.dropLast())) == steps.disk.level, let last = p.last {
            steps.shown = last
            steps.closed = false
            readTree()
        }
        let scale = scaleAt(p)
        play = Builder.Play(path: p, n: max(1, presses(p) * scale), scale: scale, at: now + 2)
    }

    func startFolder(_ now: Int64) {
        let paths = leavesUnder(StepStore.levelPath(steps.disk.level))
        guard let first = paths.first else { return }
        folder = Builder.FolderRun(paths: paths)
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
    func stopPlay() -> Bool {
        let was = folder != nil || play != nil
        folder = nil
        play = nil
        return was
    }

    func playTick(_ now: Int64) -> Bool {
        guard var p = play, now >= p.at else { return false }
        if p.k % max(1, p.scale) == 0 {
            sendPress(p.path, p.k / max(1, p.scale))
        }
        p.at = now + 1
        p.k += 1
        play = p.k >= p.n ? nil : p
        return true
    }

    func sendPress(_ p: [Int], _ j: Int) {
        for l in links {
            let a = amountAt(p, StepStore.Edge(from: l.from, to: l.to))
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
                send(Links.Envelope(to: l.to, msg: .amount(Links.Amount(pair: l.name, d: d))))
            }
        }
    }

    public func pulse(_ p: clock.Pulse) {
        let t = p.humanTick(tickMs)
        if t != now {
            now = t
        }
        if folder != nil || play != nil {
            _ = nextFolderStep(now) || playTick(now)
        }
    }

    public func folderPlay() {
        if !stopPlay() {
            startFolder(now)
        }
    }
}
