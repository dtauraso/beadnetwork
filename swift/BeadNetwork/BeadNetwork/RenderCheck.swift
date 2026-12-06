import SwiftUI
import RealityKit
import UIKit

struct RenderCheck: View {
    @State private var input = InputLog()

    var body: some View {
        ZStack(alignment: .topLeading) {
            RealityView { content in
                content.camera = .virtual
                content.add(makeScene())
            }
            .ignoresSafeArea()
            InputCatcher(log: $input)
                .ignoresSafeArea()
            VStack(alignment: .leading, spacing: 6) {
                Text("1  translucent ring, depthWrite off: the red bead inside it shows")
                Text("2  label, depthTest off: \"AXIS\" shows through the grey wall")
                Text("3  draw order: green drawn after blue, on top where they overlap")
                Text("4  camera: fov from FocalPixels, the ring is round, not stretched")
                Text("5  instancing: 200 small rings at the bottom (\(instancingMode))")
                Divider()
                Text("hover: \(input.hover)")
                Text("wheel / two-finger scroll: \(input.wheel)")
                Text("modifiers: \(input.mods)")
                Text("pinch: \(input.pinch)")
            }
            .font(.system(size: 15, design: .monospaced))
            .padding(12)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 10))
            .padding()
            .allowsHitTesting(false)
        }
    }
}

private let focalPx: Float = 900

private var instancingMode: String {
    if #available(iOS 26.0, *) { return "GPU instancing" }
    return "one entity each: iPadOS 18 has no MeshInstancesComponent"
}

private func makeScene() -> Entity {
    let root = Entity()

    let cam = Entity()
    let heightPx = Float(UIScreen.main.bounds.height)
    let fov = 2 * atan(heightPx / (2 * focalPx)) * 180 / .pi
    cam.components.set(PerspectiveCameraComponent(near: 0.1, far: 20000, fieldOfViewInDegrees: fov))
    cam.look(at: .zero, from: [0, 0, 500], relativeTo: nil)
    root.addChild(cam)

    let light = DirectionalLight()
    light.look(at: .zero, from: [200, 300, 400], relativeTo: nil)
    root.addChild(light)

    var ringMat = PhysicallyBasedMaterial()
    ringMat.baseColor = .init(tint: .systemTeal)
    ringMat.blending = .transparent(opacity: .init(floatLiteral: 0.35))
    ringMat.writesDepth = false
    let ring = ModelEntity(mesh: torusMesh(major: 70, minor: 22), materials: [ringMat])
    ring.position = [-150, 40, 0]
    root.addChild(ring)
    let bead = ModelEntity(mesh: .generateSphere(radius: 14), materials: [UnlitMaterial(color: .systemRed)])
    bead.position = [-150 + 70, 40, 0]
    root.addChild(bead)

    let wall = ModelEntity(mesh: .generateBox(width: 140, height: 90, depth: 4), materials: [SimpleMaterial(color: .gray, isMetallic: false)])
    wall.position = [60, 60, 40]
    root.addChild(wall)
    var labelMat = UnlitMaterial(color: .systemYellow)
    labelMat.readsDepth = false
    labelMat.writesDepth = false
    let label = ModelEntity(mesh: .generateText("AXIS", extrusionDepth: 1, font: .systemFont(ofSize: 36)), materials: [labelMat])
    label.position = [20, 45, -60]
    root.addChild(label)

    let group = ModelSortGroup(depthPass: nil)
    let blue = ModelEntity(mesh: .generatePlane(width: 90, height: 60), materials: [UnlitMaterial(color: .systemBlue)])
    blue.position = [170, -20, 0]
    blue.components.set(ModelSortGroupComponent(group: group, order: 1))
    let green = ModelEntity(mesh: .generatePlane(width: 90, height: 60), materials: [UnlitMaterial(color: .systemGreen.withAlphaComponent(0.8))])
    green.position = [210, 0, -30]
    green.components.set(ModelSortGroupComponent(group: group, order: 2))
    var greenMat = UnlitMaterial(color: .systemGreen)
    greenMat.readsDepth = false
    green.model?.materials = [greenMat]
    root.addChild(blue)
    root.addChild(green)

    let small = torusMesh(major: 7, minor: 2.5)
    let instanced = ModelEntity(mesh: small, materials: [UnlitMaterial(color: .systemOrange)])
    var transforms: [Transform] = []
    for i in 0..<200 {
        let x = Float(i % 40) * 14 - 280
        let y = Float(i / 40) * 14 - 190
        transforms.append(Transform(scale: .one, rotation: simd_quatf(angle: Float(i) * 0.2, axis: [1, 0, 0]), translation: [x, y, 0]))
    }
    if #available(iOS 26.0, *), let inst = try? makeInstances(transforms, mesh: small) {
        instanced.components.set(inst)
        root.addChild(instanced)
    } else {
        for t in transforms {
            let e = ModelEntity(mesh: small, materials: [UnlitMaterial(color: .systemOrange)])
            e.transform = t
            root.addChild(e)
        }
    }

    return root
}

@available(iOS 26.0, *)
private func makeInstances(_ ts: [Transform], mesh: MeshResource) throws -> MeshInstancesComponent {
    let data = try LowLevelInstanceData(instanceCount: ts.count)
    data.withMutableTransforms { m in
        for (i, t) in ts.enumerated() { m[i] = t.matrix }
    }
    return try MeshInstancesComponent(mesh: mesh, instances: data)
}


private func torusMesh(major R: Float, minor r: Float, seg: Int = 48, side: Int = 16) -> MeshResource {
    var pos: [SIMD3<Float>] = []
    var nrm: [SIMD3<Float>] = []
    var idx: [UInt32] = []
    for i in 0...seg {
        let u = Float(i) / Float(seg) * 2 * .pi
        for j in 0...side {
            let v = Float(j) / Float(side) * 2 * .pi
            let c = SIMD3<Float>(cos(u) * R, sin(u) * R, 0)
            let n = SIMD3<Float>(cos(u) * cos(v), sin(u) * cos(v), sin(v))
            pos.append(c + n * r)
            nrm.append(n)
        }
    }
    let w = UInt32(side + 1)
    for i in 0..<UInt32(seg) {
        for j in 0..<UInt32(side) {
            let a = i * w + j, b = (i + 1) * w + j
            idx += [a, b, a + 1, b, b + 1, a + 1]
        }
    }
    var d = MeshDescriptor()
    d.positions = MeshBuffers.Positions(pos)
    d.normals = MeshBuffers.Normals(nrm)
    d.primitives = .triangles(idx)
    return try! MeshResource.generate(from: [d])
}

struct InputLog {
    var hover = "—"
    var wheel = "—"
    var mods = "—"
    var pinch = "—"
}

struct InputCatcher: UIViewRepresentable {
    @Binding var log: InputLog

    func makeUIView(context: Context) -> UIView {
        let v = UIView()
        v.backgroundColor = .clear
        let hover = UIHoverGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.hover(_:)))
        let scroll = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.scroll(_:)))
        scroll.allowedScrollTypesMask = .all
        scroll.allowedTouchTypes = []
        let pinch = UIPinchGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.pinch(_:)))
        for g in [hover, scroll, pinch] as [UIGestureRecognizer] {
            g.delegate = context.coordinator
            v.addGestureRecognizer(g)
        }
        return v
    }

    func updateUIView(_ uiView: UIView, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(log: $log) }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var log: Binding<InputLog>
        var wheelTotal = CGPoint.zero
        init(log: Binding<InputLog>) { self.log = log }

        func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith o: UIGestureRecognizer) -> Bool { true }

        private func mods(_ g: UIGestureRecognizer) {
            let f = g.modifierFlags
            var s: [String] = []
            if f.contains(.control) { s.append("ctrl") }
            if f.contains(.shift) { s.append("shift") }
            if f.contains(.alternate) { s.append("alt") }
            if f.contains(.command) { s.append("cmd") }
            log.wrappedValue.mods = s.isEmpty ? "none" : s.joined(separator: "+")
        }

        @objc func hover(_ g: UIHoverGestureRecognizer) {
            let p = g.location(in: g.view)
            log.wrappedValue.hover = g.state == .ended ? "left" : "\(Int(p.x)), \(Int(p.y))"
            mods(g)
        }

        @objc func scroll(_ g: UIPanGestureRecognizer) {
            let t = g.translation(in: g.view)
            if g.state == .began { wheelTotal = .zero }
            log.wrappedValue.wheel = "dx \(Int(wheelTotal.x + t.x)) dy \(Int(wheelTotal.y + t.y))"
            mods(g)
        }

        @objc func pinch(_ g: UIPinchGestureRecognizer) {
            log.wrappedValue.pinch = String(format: "%.2f", g.scale)
            mods(g)
        }
    }
}
