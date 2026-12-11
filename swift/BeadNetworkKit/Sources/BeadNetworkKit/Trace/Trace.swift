import os

public enum Trace {
    public static let subsystem = "com.dtauraso.BeadNetwork"

    public static func log(_ owner: String) -> Logger {
        Logger(subsystem: subsystem, category: owner)
    }

    public static func signposter(_ owner: String) -> OSSignposter {
        OSSignposter(subsystem: subsystem, category: owner)
    }

    public static func node(_ id: String) -> String {
        "node \(id)"
    }

    static let clock = signposter("Clock")
    static let publish = signposter("Publish")
}
