import Foundation

extension Scenes {
    public static func removeTopStep(_ scene: URL, _ k: Int) throws {
        let fm = FileManager.default
        try fm.removeItem(at: topStepDir(scene, k))
        for (i, s) in topSteps(scene).enumerated() where s != i + 1 {
            try fm.moveItem(at: topStepDir(scene, s), to: topStepDir(scene, i + 1))
        }
    }

    public static func swapTopSteps(_ scene: URL, _ a: Int, _ b: Int) throws {
        let fm = FileManager.default
        let da = topStepDir(scene, a), db = topStepDir(scene, b)
        let swap = topStepsDir(scene).appending(path: "\(a).swap", directoryHint: .isDirectory)
        try fm.moveItem(at: da, to: swap)
        try fm.moveItem(at: db, to: da)
        try fm.moveItem(at: swap, to: db)
    }

    public static func insertTopStep(_ scene: URL, after: Int, drop: String) throws -> Int {
        let fm = FileManager.default
        let tops = topSteps(scene)
        guard tops.contains(after) else {
            throw CocoaError(.fileNoSuchFile, userInfo: [NSLocalizedDescriptionKey: "there is no top step \(after) to copy"])
        }
        let tmp = topStepsDir(scene).appending(path: "inserting", directoryHint: .isDirectory)
        if fm.fileExists(atPath: tmp.path) {
            try fm.removeItem(at: tmp)
        }
        try fm.copyItem(at: topStepDir(scene, after), to: tmp)
        if !drop.isEmpty, fm.fileExists(atPath: tmp.appending(path: drop).path) {
            try fm.removeItem(at: tmp.appending(path: drop))
        }
        let name = tmp.appending(path: StepStore.fileStepName)
        if fm.fileExists(atPath: name.path) {
            try fm.removeItem(at: name)
        }
        for t in tops.reversed() where t > after {
            try fm.moveItem(at: topStepDir(scene, t), to: topStepDir(scene, t + 1))
        }
        try fm.moveItem(at: tmp, to: topStepDir(scene, after + 1))
        return after + 1
    }
}
