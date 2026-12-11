import Foundation

extension Camera {
    public static let blockRelPath = "view/camera.bin"

    public static func blockPath(_ sceneRoot: URL) -> URL {
        sceneRoot.appending(path: blockRelPath)
    }

    static let valueCount = 8

    public static func writeViewpoint(_ url: URL, _ v: Viewpoint) throws {
        var out = Data()
        for x in [v.pivot.x, v.pivot.y, v.pivot.z, v.r, v.pos.phi, v.pos.theta, v.up.phi, v.up.theta] {
            withUnsafeBytes(of: UInt32(8).littleEndian) { out.append(contentsOf: $0) }
            withUnsafeBytes(of: x.bitPattern.littleEndian) { out.append(contentsOf: $0) }
        }
        try Files.writeIfChanged(url, out)
    }

    public static func readViewpoint(_ url: URL) -> Viewpoint? {
        guard let raw = try? Data(contentsOf: url) else {
            return nil
        }
        let bytes = [UInt8](raw)
        var values: [Double] = []
        var off = 0
        for _ in 0..<valueCount {
            guard off + 4 <= bytes.count else {
                return nil
            }
            let n = Int(bytes[off..<off + 4].reversed().reduce(UInt32(0)) { $0 << 8 | UInt32($1) })
            off += 4
            guard off + n <= bytes.count, n >= 8 else {
                return nil
            }
            let bits = bytes[off..<off + 8].reversed().reduce(UInt64(0)) { $0 << 8 | UInt64($1) }
            values.append(Double(bitPattern: bits))
            off += n
        }
        return Viewpoint(
            pivot: Vec3(values[0], values[1], values[2]),
            r: values[3],
            pos: Dir(phi: values[4], theta: values[5]),
            up: Dir(phi: values[6], theta: values[7])
        )
    }

    public static func loadSceneViewpoint(_ scene: URL) -> Viewpoint {
        readViewpoint(blockPath(scene)) ?? .initial
    }

    public static func persistViewpoint(_ scene: URL, _ v: Viewpoint) {
        let url = blockPath(scene)
        do {
            try writeViewpoint(url, v)
        } catch {
            Files.logPersistErr("scene_camera_persist", url, error)
        }
    }
}
