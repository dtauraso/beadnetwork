import Foundation

extension Camera {
    static let key = "camera"

    static func values(_ v: Viewpoint) -> [Double] {
        [v.pivot.x, v.pivot.y, v.pivot.z, v.r, v.pos.phi, v.pos.theta, v.up.phi, v.up.theta]
    }

    static func viewpoint(_ values: [Double]) -> Viewpoint? {
        guard values.count == 8 else {
            return nil
        }
        return Viewpoint(
            pivot: Vec3(values[0], values[1], values[2]),
            r: values[3],
            pos: Dir(phi: values[4], theta: values[5]),
            up: Dir(phi: values[6], theta: values[7])
        )
    }

    public static func loadSceneViewpoint(_ scene: URL) -> Viewpoint {
        (UserDefaults.standard.array(forKey: ViewState.key(scene, key)) as? [Double]).flatMap(viewpoint) ?? .initial
    }

    public static func persistViewpoint(_ scene: URL, _ v: Viewpoint) {
        ViewState.set(scene, key, values(v))
    }
}
