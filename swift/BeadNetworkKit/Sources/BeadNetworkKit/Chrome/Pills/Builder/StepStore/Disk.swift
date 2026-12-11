import Foundation

extension StepStore {
    public struct Disk: Sendable {
        public var root: URL?
        public var level = ""
        public var nums: [Int] = []
        public var names: [Int: String] = [:]
        public var heads: [Int: Step] = [:]

        public init(root: URL?) {
            self.root = root
        }

        public var lvl: URL? {
            guard let root else { return nil }
            return level.isEmpty ? root : root.appending(path: level, directoryHint: .isDirectory)
        }

        public var numbers: [Int] { nums.isEmpty ? [1] : nums }

        public mutating func readNumbers() {
            guard let lvl else { return }
            nums = readStepNumbers(lvl)
            names = [:]
            for n in numbers {
                if let name = Files.read(stepDir(lvl, n).appending(path: fileStepName), as: String.self), !name.isEmpty {
                    names[n] = name
                }
            }
        }

        public func stepLabel(_ n: Int) -> String {
            if let name = names[n], !name.isEmpty {
                return "\(n) · \(name)"
            }
            return String(n)
        }

        public mutating func nameStep(_ n: Int, _ name: String) -> String {
            var name = name.trimmingCharacters(in: .whitespacesAndNewlines)
            if name == "step \(n)" {
                name = ""
            }
            guard let lvl else {
                return "steps are kept in the scene's steps/ folder, and this scene has none, so the name was not kept"
            }
            let path = stepDir(lvl, n).appending(path: fileStepName)
            do {
                if name.isEmpty {
                    if FileManager.default.fileExists(atPath: path.path) {
                        try FileManager.default.removeItem(at: path)
                    }
                } else {
                    try Files.writeAtomic(path, name)
                }
            } catch {
                return "step \(n): \(error)"
            }
            names[n] = name
            return ""
        }

        public mutating func stepHead(_ step: Int) -> Step {
            if let s = heads[step] {
                return s
            }
            let s = lvl.map { readStep(stepDir($0, step)) } ?? Step()
            heads[step] = s
            return s
        }

        public func headOf(_ step: Int) -> Step { heads[step] ?? Step() }

        public func writeHeads() throws {
            guard let lvl else { return }
            for (step, s) in heads {
                try writeStep(stepDir(lvl, step), s)
            }
        }

        func swapSteps(_ ns: [Int], _ n: Int, _ by: Int) throws -> (Int, String) {
            let i = (ns.firstIndex(of: n) ?? -1) + by
            if i < 0 || i >= ns.count {
                return (n, "step \(n) is already the \(by < 0 ? "first" : "last") step, so it stays")
            }
            guard let lvl else { return (n, "") }
            let k = ns[i]
            let a = stepDir(lvl, n), b = stepDir(lvl, k)
            let swap = lvl.appending(path: dirSteps).appending(path: "\(n).swap")
            let fm = FileManager.default
            try fm.moveItem(at: a, to: swap)
            try fm.moveItem(at: b, to: a)
            try fm.moveItem(at: swap, to: b)
            return (k, "")
        }

        public func shiftSteps(_ ns: [Int], after: Int, by: Int) throws {
            guard let lvl else { return }
            var later = ns.filter { $0 > after }
            if by > 0 {
                later.reverse()
            }
            for k in later {
                try FileManager.default.moveItem(at: stepDir(lvl, k), to: stepDir(lvl, k + by))
            }
        }

        public func moveDir(_ ns: [Int], from: Int, to: Int) throws -> String {
            let by = to < from ? -1 : 1
            var at = from
            while at != to {
                let (next, refused) = try swapSteps(ns, at, by)
                if !refused.isEmpty {
                    return refused
                }
                at = next
            }
            return ""
        }
    }
}
