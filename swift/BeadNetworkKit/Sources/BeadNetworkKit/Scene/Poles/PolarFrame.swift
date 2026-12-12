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

    @MainActor static func arcMesh(_ g: Geometry, _ arc: Arc) throws -> MeshResource {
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
