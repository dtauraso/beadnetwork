import CoreGraphics
import CoreText
import Foundation
import RealityKit

enum PolarFrame {
    typealias Vec3 = Vectors.Vec3

    struct Geometry {
        let poleLen, poleRadius, coneH, coneBaseR, arcR, arcTube, arcMid, hhR, arcHH: Double

        init(scale: Double) {
            let k = max(scale.rounded(), 1)
            poleLen = k * 1.3
            poleRadius = max(k * 0.01, 1)
            coneH = k * 0.12
            coneBaseR = k * 0.05
            arcR = poleLen * 0.68
            arcTube = max(k * 0.012, 1.2)
            arcMid = arcR * 1.12 * 0.5.squareRoot()
            hhR = max(k * 0.04, 3)
            arcHH = arcR * 0.5.squareRoot()
        }
    }

    struct Arc {
        let color: UInt32
        let label: String
        let place: @Sendable (Double, Double) -> Vec3
    }

    static let green: UInt32 = 0x22dd55
    static let red: UInt32 = 0xdd3333
    static let blue: UInt32 = 0x3366dd
    static let handholdColor: UInt32 = 0xcc8844

    static let baseArcs = [
        Arc(color: 0xdd33cc, label: "φ") { x, y in Vec3(x, y, 0) },
        Arc(color: 0xdddd22, label: "θ") { x, y in Vec3(x, 0, y) },
    ]

    static let phiCircles: [(Double, Double, UInt32, String)] = [
        (1, 1, 0xff8c00, "φ π/2"), (1, -1, 0x9370db, "φ π"),
        (-1, 1, 0x9acd32, "φ π/2 θ π"), (-1, -1, 0xcd853f, "φ π θ π"),
    ]
    static let phiCirclesThetaHalf: [(Double, Double, UInt32, String)] = [
        (1, 1, 0x9acd32, "φ π/2 θ π/2"), (1, -1, 0x9acd32, "φ π/2 θ 3π/2"),
        (-1, 1, 0x00ced1, "φ π θ π/2"), (-1, -1, 0x9370db, "φ π θ 3π/2"),
    ]
    static let thetaCircles: [(Double, Double, UInt32, String)] = [
        (1, 1, 0x00ced1, "φ π/2 θ π/2"), (1, -1, 0x9370db, "φ π/2 θ 2π"),
        (-1, 1, 0xff69b4, "φ π/2 θ π"), (-1, -1, 0x9acd32, "φ π/2 θ 3π/2"),
    ]

    static var octantArcs: [Arc] {
        phiCircles.map { sx, sy, c, l in Arc(color: c, label: l) { x, y in Vec3(sx * x, sy * y, 0) } }
            + phiCirclesThetaHalf.map { sy, sz, c, l in Arc(color: c, label: l) { x, y in Vec3(0, sy * y, sz * x) } }
            + thetaCircles.map { sx, sz, c, l in Arc(color: c, label: l) { x, y in Vec3(sx * x, 0, sz * y) } }
    }

    static func arcMesh(_ g: Geometry, _ arc: Arc) throws -> MeshResource {
        let nu = 12, nv = 8
        var pts: [SIMD3<Float>] = []
        for i in 0...nu {
            let u = Double.pi / 2 * Double(i) / Double(nu)
            for j in 0..<nv {
                let v = 2 * Double.pi * Double(j) / Double(nv)
                let ring = g.arcR + g.arcTube * cos(v)
                let p = arc.place(ring * cos(u), ring * sin(u))
                pts.append(SIMD3<Float>(p.add(normal(arc).scale(g.arcTube * sin(v)))))
            }
        }
        var ix: [UInt32] = []
        for i in 0..<nu {
            for j in 0..<nv {
                let a = UInt32(i * nv + j), b = UInt32(i * nv + (j + 1) % nv)
                let c = UInt32((i + 1) * nv + j), d = UInt32((i + 1) * nv + (j + 1) % nv)
                ix += [a, c, b, b, c, d]
            }
        }
        var desc = MeshDescriptor(name: "polar-arc")
        desc.positions = MeshBuffers.Positions(pts)
        desc.primitives = .triangles(ix)
        return try MeshResource.generate(from: [desc])
    }

    static func normal(_ arc: Arc) -> Vec3 {
        arc.place(1, 0).cross(arc.place(0, 1)).normalize()
    }

    static func labelImage(_ text: String, _ color: UInt32) -> (image: CGImage, aspect: Double)? {
        let fontPx: CGFloat = 44, heightPx: CGFloat = 64, pad: CGFloat = 12
        let font = CTFontCreateUIFontForLanguage(.emphasizedSystem, fontPx, nil) ?? CTFontCreateWithName("Helvetica-Bold" as CFString, fontPx, nil)
        let c = NodeShape.color(color)
        var r: CGFloat = 0, gr: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        c.getRed(&r, green: &gr, blue: &b, alpha: &a)
        let attrs = [kCTFontAttributeName: font, kCTForegroundColorAttributeName: CGColor(srgbRed: r, green: gr, blue: b, alpha: 1)] as CFDictionary
        let line = CTLineCreateWithAttributedString(CFAttributedStringCreate(nil, text as CFString, attrs))
        let w = max(ceil(CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))) + 2 * pad, heightPx)
        guard let ctx = CGContext(data: nil, width: Int(w), height: Int(heightPx), bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            return nil
        }
        let textW = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
        ctx.textPosition = CGPoint(x: (w - textW) / 2, y: (heightPx - CTFontGetAscent(font) + CTFontGetDescent(font)) / 2)
        CTLineDraw(line, ctx)
        guard let image = ctx.makeImage() else {
            return nil
        }
        return (image, Double(w / heightPx))
    }
}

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
    }

    let root = Entity()
    var shown: [Frame]?
    var labels: [ModelEntity] = []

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
        guard frames != shown else {
            return
        }
        shown = frames
        root.children.removeAll()
        labels = []
        for f in frames {
            root.addChild(build(f))
        }
    }

    func place(_ turn: simd_quatf) {
        for l in labels {
            l.orientation = turn
        }
    }

    func unlit(_ hex: UInt32) -> UnlitMaterial {
        var m = UnlitMaterial(color: NodeShape.color(hex))
        m.faceCulling = .none
        return m
    }

    func build(_ f: Frame) -> Entity {
        let g = PolarFrame.Geometry(scale: f.scale)
        let frame = Entity()
        frame.position = SIMD3<Float>(f.center)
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
            label(frame, text + sfx, color, d.scale(g.poleLen + g.coneH * 2), g.poleLen * 0.12)
        }
        let arcs = f.octants ? PolarFrame.octantArcs : PolarFrame.baseArcs
        for arc in arcs {
            if let mesh = try? PolarFrame.arcMesh(g, arc) {
                frame.addChild(ModelEntity(mesh: mesh, materials: [unlit(arc.color)]))
            }
            label(frame, arc.label, arc.color, arc.place(g.arcMid, g.arcMid), g.poleLen * (f.octants ? 0.11 : 0.14))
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
        return frame
    }

    func label(_ parent: Entity, _ text: String, _ color: UInt32, _ at: Vec3, _ size: Double) {
        guard let img = PolarFrame.labelImage(text, color),
              let texture = try? TextureResource(image: img.image, options: .init(semantic: .color)) else {
            return
        }
        var m = UnlitMaterial(texture: texture)
        m.blending = .transparent(opacity: .init(floatLiteral: 1))
        m.readsDepth = false
        m.writesDepth = false
        let e = ModelEntity(mesh: .generatePlane(width: Float(size * img.aspect), height: Float(size)), materials: [m])
        e.components.set(ModelSortGroupComponent(group: LabelEntities.overlay, order: 1))
        e.position = SIMD3<Float>(at)
        parent.addChild(e)
        labels.append(e)
    }
}
