import SwiftUI
import RealityKit
import UIKit

struct RenderCheck: View {
    @State private var input = InputLog()

    private func press(_ key: String) {
        input.keyCount += 1
        input.key = "\(key) (\(input.keyCount))"
        print("CHECK key", key)
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            GeometryReader { geo in
                RealityView { content in
                    print("CHECK scene built")
                    content.camera = .virtual
                    content.add(makeScene(heightPx: Float(geo.size.height)))
                }
            }
            .ignoresSafeArea()
            Color.clear
                .contentShape(Rectangle())
                .ignoresSafeArea()
                .simultaneousGesture(DragGesture(minimumDistance: 0)
                    .onChanged { v in input.touch = "\(Int(v.location.x)), \(Int(v.location.y))"; print("CHECK touch", v.location) }
                    .onEnded { _ in input.touch = "lifted" })
                .simultaneousGesture(MagnifyGesture()
                    .onChanged { v in input.pinch = String(format: "%.2f", v.magnification); print("CHECK pinch", v.magnification) }
                    .onEnded { v in input.pinch = String(format: "%.2f (ended)", v.magnification) })
                .gesture(WheelGesture { t in
                    input.wheel = "dx \(Int(t.x)) dy \(Int(t.y))"
                    print("CHECK wheel", t)
                })
                .gesture(TwoFingerDrag { t in
                    input.twoFinger = "dx \(Int(t.x)) dy \(Int(t.y))"
                    print("CHECK twofinger", t)
                })
                .gesture(HoverGesture { p, ended in
                    input.hover = ended ? "left" : "\(Int(p.x)), \(Int(p.y))"
                    print("CHECK hover", p, ended)
                })
            VStack(alignment: .leading, spacing: 6) {
                Text("1  translucent ring, depthWrite off: the red bead inside it shows")
                Text("2  label, depthTest off: \"AXIS\" shows through the grey wall")
                Text("3  draw order: green drawn after blue, on top where they overlap")
                Text("4  camera: fov from FocalPixels, the ring is round, not stretched")
                Text("5  instancing: 200 small rings at the bottom, GPU instancing")
                Text("6  canvas label: \"θ phi\" drawn into an image, through the wall, facing you")
                Divider()
                Text("touch: \(input.touch)")
                Text("hover: \(input.hover)")
                Text("wheel / two-finger scroll: \(input.wheel)")
                Text("two-finger drag: \(input.twoFinger)")
                Text("pinch: \(input.pinch)")
                Text("key: \(input.key)")
            }
            .font(.system(size: 15, design: .monospaced))
            .padding(12)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 10))
            .padding()
            .allowsHitTesting(false)
            HStack(spacing: 12) {
                KeyButton(title: "Backspace", symbol: "delete.left") { press("Backspace") }
                KeyButton(title: "Delete", symbol: "delete.right") { press("Delete") }
            }
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        }
    }
}

private let focalPx: Float = 900


private func makeScene(heightPx: Float) -> Entity {
    let root = Entity() 

    let cam = Entity()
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

    if let sprite = canvasLabel("θ phi", color: .systemPink, height: 26) {
        sprite.position = [60, 88, -60]
        sprite.orientation = simd_quatf(angle: 70 * .pi / 180, axis: [0, 1, 0])
        root.addChild(sprite)
    }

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
    instanced.components.set(try! makeInstances(transforms, mesh: small))
    root.addChild(instanced)

    return root
}

private func makeInstances(_ ts: [Transform], mesh: MeshResource) throws -> MeshInstancesComponent {
    let data = try LowLevelInstanceData(instanceCount: ts.count)
    data.withMutableTransforms { m in
        for (i, t) in ts.enumerated() { m[i] = t.matrix }
    }
    return try MeshInstancesComponent(mesh: mesh, instances: data)
}


private func canvasLabel(_ text: String, color: UIColor, height: Float) -> Entity? {
    let fontPx: CGFloat = 44, heightPx: CGFloat = 64, padPx: CGFloat = 12
    let attrs: [NSAttributedString.Key: Any] = [.font: UIFont.boldSystemFont(ofSize: fontPx), .foregroundColor: color]
    let textSize = (text as NSString).size(withAttributes: attrs)
    let widthPx = max(ceil(textSize.width) + padPx * 2, heightPx)
    let format = UIGraphicsImageRendererFormat()
    format.scale = 2
    format.opaque = false
    let image = UIGraphicsImageRenderer(size: CGSize(width: widthPx, height: heightPx), format: format).image { _ in
        (text as NSString).draw(at: CGPoint(x: (widthPx - textSize.width) / 2, y: (heightPx - textSize.height) / 2), withAttributes: attrs)
    }
    guard let cg = image.cgImage,
          let tex = try? TextureResource(image: cg, options: .init(semantic: .color)) else { return nil }
    var mat = UnlitMaterial()
    mat.color = .init(texture: .init(tex))
    mat.blending = .transparent(opacity: 1.0)
    mat.readsDepth = false
    mat.writesDepth = false
    let aspect = Float(widthPx / heightPx)
    let e = ModelEntity(mesh: .generatePlane(width: height * aspect, height: height), materials: [mat])
    e.components.set(BillboardComponent())
    return e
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

struct KeyButton: View {
    var title: String
    var symbol: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.system(size: 17, weight: .medium))
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
        }
        .buttonStyle(.bordered)
    }
}

struct InputLog {
    var key = "—"
    var touch = "—"
    var hover = "—"
    var wheel = "—"
    var pinch = "—"
    var twoFinger = "—"
    var keyCount = 0
}

struct TwoFingerDrag: UIGestureRecognizerRepresentable {
    var onChange: (CGPoint) -> Void

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let g = UIPanGestureRecognizer()
        g.minimumNumberOfTouches = 2
        g.maximumNumberOfTouches = 2
        g.delegate = context.coordinator
        return g
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith o: UIGestureRecognizer) -> Bool { true }
    }

    func handleUIGestureRecognizerAction(_ g: UIPanGestureRecognizer, context: Context) {
        onChange(g.translation(in: g.view))
    }
}

struct WheelGesture: UIGestureRecognizerRepresentable {
    var onChange: (CGPoint) -> Void

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let g = UIPanGestureRecognizer()
        g.allowedScrollTypesMask = .all
        g.allowedTouchTypes = []
        return g
    }

    func handleUIGestureRecognizerAction(_ g: UIPanGestureRecognizer, context: Context) {
        onChange(g.translation(in: g.view))
    }
}

struct HoverGesture: UIGestureRecognizerRepresentable {
    var onChange: (CGPoint, Bool) -> Void

    func makeUIGestureRecognizer(context: Context) -> UIHoverGestureRecognizer {
        UIHoverGestureRecognizer()
    }

    func handleUIGestureRecognizerAction(_ g: UIHoverGestureRecognizer, context: Context) {
        onChange(g.location(in: g.view), g.state == .ended || g.state == .cancelled)
    }
}
