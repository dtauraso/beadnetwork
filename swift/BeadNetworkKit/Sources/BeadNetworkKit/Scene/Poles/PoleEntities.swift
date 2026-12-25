import Foundation
import RealityKit

@MainActor
final class PoleEntities {
    typealias Vec3 = Vectors.Vec3

    struct Node: Hashable {
        var id: String
        var center: Vec3
        var radius: Double
        var selected: Bool
    }

    struct Frame: Hashable {
        var center: Vec3
        var scale: Double
        var tag: String?
        var octants: Bool

        var shape: Frame { Frame(center: .zero, scale: scale, tag: tag, octants: octants) }
    }

    let root = Entity()
    var built: [Frame: (frame: Entity, labels: [ModelEntity])] = [:]

    static var poleRingR: Double { 6 * lattice.beadStepR }

    func show(_ flags: OverlayFlags.State, sceneCenter: Vec3, sceneScale: Double, nodes: [Node]) {
        var frames: [Frame] = []
        if flags["scenePoles"] {
            frames.append(Frame(center: sceneCenter, scale: sceneScale, tag: nil, octants: false))
        }
        if flags["nodePoles"] {
            frames += nodes.map { Frame(center: $0.center, scale: $0.radius, tag: "(\($0.id))", octants: false) }
        }
        if flags["nodePoleSphere"] {
            frames += nodes.filter { flags["allPoleSpheres"] || $0.selected }
                .map { Frame(center: $0.center, scale: Self.poleRingR, tag: "(\($0.id))", octants: true) }
        }
        let keep = Set(frames.map(\.shape))
        for shape in built.keys where !keep.contains(shape) {
            built.removeValue(forKey: shape)?.frame.removeFromParent()
        }
        frames.forEach(put)
    }

    func put(_ f: Frame) {
        let b = built[f.shape] ?? build(f.shape)
        b.frame.position = SIMD3<Float>(f.center)
        if b.frame.parent == nil {
            root.addChild(b.frame)
        }
        built[f.shape] = b
    }

    func sphere(_ id: String, at center: Vec3?) {
        let f = Frame(center: center ?? .zero, scale: Self.poleRingR, tag: "(\(id))", octants: true)
        if center != nil {
            put(f)
        } else {
            built.removeValue(forKey: f.shape)?.frame.removeFromParent()
        }
    }

    private func own(_ id: String) -> [Frame] {
        [Frame(center: .zero, scale: Double(SceneEntities.nodeRadius), tag: "(\(id))", octants: false),
         Frame(center: .zero, scale: Self.poleRingR, tag: "(\(id))", octants: true)]
    }

    func add(_ n: Node, _ flags: OverlayFlags.State) {
        if flags["nodePoles"] {
            put(Frame(center: n.center, scale: n.radius, tag: "(\(n.id))", octants: false))
        }
        if flags["nodePoleSphere"] && flags["allPoleSpheres"] {
            sphere(n.id, at: n.center)
        }
    }

    func remove(_ id: String) { own(id).forEach { built.removeValue(forKey: $0)?.frame.removeFromParent() } }

    func move(_ id: String, _ center: Vec3) { own(id).forEach { built[$0]?.frame.position = SIMD3<Float>(center) } }

    func place(_ turn: simd_quatf) {
        for l in built.values.flatMap(\.labels) {
            l.orientation = turn
        }
    }

    func unlit(_ hex: UInt32) -> UnlitMaterial {
        var m = UnlitMaterial(color: NodeShape.color(hex))
        m.faceCulling = .none
        return m
    }

    func build(_ f: Frame) -> (frame: Entity, labels: [ModelEntity]) {
        let g = PolarFrame.Geometry(scale: f.scale)
        let frame = Entity()
        var labels: [ModelEntity] = []
        let sfx = f.tag.map { " \($0)" } ?? ""
        let shaft = MeshResource.generateCylinder(height: Float(g.poleLen), radius: Float(g.poleRadius))
        let cone = MeshResource.generateCone(height: Float(g.coneH), radius: Float(g.coneBaseR))
        var axes: [(Vec3, UInt32, String)] = [
            (Vec3(0, 1, 0), PolarFrame.green, "+Y pole φ0"),
            (Vec3(1, 0, 0), PolarFrame.red, "+X φπ/2 θ0"),
            (Vec3(0, 0, 1), PolarFrame.blue, "+Z φπ/2 θπ/2"),
        ]
        if f.octants {
            axes += [
                (Vec3(0, -1, 0), PolarFrame.green, "−Y φπ"),
                (Vec3(-1, 0, 0), PolarFrame.red, "−X φπ/2 θπ"),
                (Vec3(0, 0, -1), PolarFrame.blue, "−Z φπ/2 θ3π/2"),
            ]
        }
        for (d, color, text) in axes {
            let turn = d.y < -0.5 ? simd_quatf(angle: .pi, axis: [1, 0, 0]) : simd_quatf(from: [0, 1, 0], to: SIMD3<Float>(d))
            let s = ModelEntity(mesh: shaft, materials: [unlit(color)])
            s.orientation = turn
            s.position = SIMD3<Float>(d.scale(g.poleLen / 2))
            let c = ModelEntity(mesh: cone, materials: [unlit(color)])
            c.orientation = turn
            c.position = SIMD3<Float>(d.scale(g.poleLen + g.coneH / 2))
            frame.addChild(s)
            frame.addChild(c)
            labels += label(frame, text + sfx, color, d.scale(g.poleLen + g.coneH * 2), g.poleLen * 0.12)
        }
        let arcs = f.octants ? PolarFrame.octantArcs : PolarFrame.baseArcs
        for arc in arcs {
            if let mesh = try? PolarFrame.arcMesh(g, arc) {
                frame.addChild(ModelEntity(mesh: mesh, materials: [unlit(arc.color)]))
            }
            labels += label(frame, arc.label, arc.color, arc.place(g.arcMid, g.arcMid), g.poleLen * (f.octants ? 0.11 : 0.14))
        }
        if f.octants {
            let ball = MeshResource.generateSphere(radius: Float(g.hhR))
            let material = GuideEntities.handholdMaterial()
            var at = axes.map { $0.0.scale(g.arcR) }
            at += arcs.map { $0.place(g.arcHH, g.arcHH) }
            for p in at {
                let h = ModelEntity(mesh: ball, materials: [material])
                h.position = SIMD3<Float>(p)
                frame.addChild(h)
            }
        }
        return (frame, labels)
    }

    func label(_ parent: Entity, _ text: String, _ color: UInt32, _ at: Vec3, _ size: Double) -> [ModelEntity] {
        guard let img = PolarFrame.labelImage(text, color),
              let texture = try? TextureResource(image: img.image, options: .init(semantic: .color)) else {
            return []
        }
        var m = UnlitMaterial(texture: texture)
        m.blending = .transparent(opacity: .init(floatLiteral: 1))
        m.readsDepth = false
        m.writesDepth = false
        let e = ModelEntity(mesh: .generatePlane(width: Float(size * img.aspect), height: Float(size)), materials: [m])
        e.components.set(ModelSortGroupComponent(group: LabelEntities.overlay, order: 1))
        e.position = SIMD3<Float>(at)
        parent.addChild(e)
        return [e]
    }
}
