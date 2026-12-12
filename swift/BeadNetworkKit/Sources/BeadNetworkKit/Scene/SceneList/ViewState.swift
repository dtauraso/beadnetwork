import Foundation

public enum ViewState {
    static var store: UserDefaults { .standard }

    public static func key(_ scene: URL, _ name: String) -> String {
        "scene." + scene.deletingPathExtension().lastPathComponent + "." + name
    }

    public static func string(_ scene: URL, _ name: String) -> String? { store.string(forKey: key(scene, name)) }

    public static func data(_ scene: URL, _ name: String) -> Data? { store.data(forKey: key(scene, name)) }

    public static func double(_ scene: URL, _ name: String) -> Double? { store.object(forKey: key(scene, name)) as? Double }

    public static func bool(_ scene: URL, _ name: String) -> Bool? { store.object(forKey: key(scene, name)) as? Bool }

    public static func set(_ scene: URL, _ name: String, _ v: Any?) {
        store.set(v, forKey: key(scene, name))
    }

    public static func flags(_ scene: URL, _ name: String) -> [String: Bool] {
        store.dictionary(forKey: key(scene, name)) as? [String: Bool] ?? [:]
    }

    public static func setFlag(_ scene: URL, _ name: String, _ k: String, _ v: Bool?) {
        var d = flags(scene, name)
        d[k] = v
        set(scene, name, d)
    }
}
