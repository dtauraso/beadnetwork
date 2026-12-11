import Foundation

extension StepStore {
    public static let dirAmounts = "amounts"
    public static let fileFrom = "from.bin"
    public static let fileTo = "to.bin"
    public static let fileAmtPhi = "phi.bin"
    public static let fileAmtTheta = "theta.bin"
    public static let fileAmtR = "r.bin"
    public static let fileAmtIncPhi = "inc-phi.bin"
    public static let fileAmtIncTheta = "inc-theta.bin"
    public static let fileAmtIncR = "inc-r.bin"
    static let fileAmtPickedOld = "picked.bin"

    public struct Edge: Sendable, Hashable {
        public var from: String
        public var to: String
    }

    public static func pathDir(_ root: URL, _ p: [Int]) -> URL {
        p.reduce(root) { stepDir($0, $1) }
    }

    public static func amountsDir(_ stepDir: URL) -> URL { stepDir.appending(path: dirAmounts, directoryHint: .isDirectory) }

    static func amountDir(_ stepDir: URL, _ e: Edge) -> URL {
        amountsDir(stepDir).appending(path: e.from + "To" + e.to, directoryHint: .isDirectory)
    }

    static func amountFiles() -> [(String, WritableKeyPath<Builder.Amount, Int>)] {
        [(fileAmtPhi, \.d.phi), (fileAmtTheta, \.d.theta), (fileAmtR, \.d.r),
         (fileAmtIncPhi, \.inc.phi), (fileAmtIncTheta, \.inc.theta), (fileAmtIncR, \.inc.r)]
    }

    public static func readAmounts(_ stepDir: URL) -> [Edge: Builder.Amount] {
        var out: [Edge: Builder.Amount] = [:]
        let dirs = (try? FileManager.default.contentsOfDirectory(at: amountsDir(stepDir), includingPropertiesForKeys: [.isDirectoryKey])) ?? []
        for dir in dirs where (try? dir.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true {
            guard let from = Files.read(dir.appending(path: fileFrom), as: String.self),
                  let to = Files.read(dir.appending(path: fileTo), as: String.self) else { continue }
            var a = Builder.Amount()
            for (name, kp) in amountFiles() {
                readIfExists(dir.appending(path: name), &a[keyPath: kp])
            }
            out[Edge(from: from, to: to)] = a
        }
        return out
    }

    public static func writeAmount(_ stepDir: URL, _ e: Edge, _ a: Builder.Amount) throws {
        let dir = amountDir(stepDir, e)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try Files.writeAtomicIfChanged(dir.appending(path: fileFrom), e.from)
        try Files.writeAtomicIfChanged(dir.appending(path: fileTo), e.to)
        for (name, kp) in amountFiles() {
            try Files.writeAtomicIfChanged(dir.appending(path: name), a[keyPath: kp])
        }
        let old = dir.appending(path: fileAmtPickedOld)
        if FileManager.default.fileExists(atPath: old.path) {
            try FileManager.default.removeItem(at: old)
        }
    }

    public static func removeAmount(_ stepDir: URL, _ e: Edge) throws {
        let dir = amountDir(stepDir, e)
        if FileManager.default.fileExists(atPath: dir.path) {
            try FileManager.default.removeItem(at: dir)
        }
    }

    public static func leaves(_ root: URL, _ parent: [Int] = []) -> [[Int]] {
        var out: [[Int]] = []
        for n in readStepNumbers(pathDir(root, parent)) {
            let p = parent + [n]
            let kids = leaves(root, p)
            out += kids.isEmpty ? [p] : kids
        }
        return out
    }
}
