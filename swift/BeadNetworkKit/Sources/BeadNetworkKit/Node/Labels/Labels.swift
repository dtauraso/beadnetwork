import CoreGraphics
import CoreText
import Foundation
import RealityKit

enum LabelChip {
    static let padX: CGFloat = 8
    static let padY: CGFloat = 3
    static let radius: CGFloat = 4
    static let gapAboveAnchor = 4.0
    static let fontSize: CGFloat = 11
    static let pixelsPerPoint: CGFloat = 3
    static let chip = CGColor(srgbRed: 0x34 / 255, green: 0x34 / 255, blue: 0x3D / 255, alpha: 1)
    static let border = CGColor(srgbRed: 0x3A / 255, green: 0x3A / 255, blue: 0x44 / 255, alpha: 1)
    static let lit = CGColor(srgbRed: 0xE0 / 255, green: 0x8A / 255, blue: 0x1E / 255, alpha: 1)
    static let text = CGColor(srgbRed: 0xE7 / 255, green: 0xE7 / 255, blue: 0xEA / 255, alpha: 1)

    static func image(_ label: String, lit on: Bool = false) -> (image: CGImage, width: Double, height: Double)? {
        let font = CTFontCreateUIFontForLanguage(.system, fontSize, nil) ?? CTFontCreateWithName("Helvetica" as CFString, fontSize, nil)
        let attrs = [kCTFontAttributeName: font, kCTForegroundColorAttributeName: text] as CFDictionary
        let line = CTLineCreateWithAttributedString(CFAttributedStringCreate(nil, label as CFString, attrs))
        let textW = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
        let w = ceil(textW + 2 * padX), h = ceil(fontSize * 1.25 + 2 * padY)
        let s = pixelsPerPoint
        guard let ctx = CGContext(data: nil, width: Int(w * s), height: Int(h * s), bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            return nil
        }
        ctx.scaleBy(x: s, y: s)
        let box = CGPath(roundedRect: CGRect(x: 0.5, y: 0.5, width: w - 1, height: h - 1), cornerWidth: radius, cornerHeight: radius, transform: nil)
        ctx.addPath(box)
        ctx.setFillColor(on ? lit : chip)
        ctx.fillPath()
        ctx.addPath(box)
        ctx.setStrokeColor(on ? lit : border)
        ctx.setLineWidth(1)
        ctx.strokePath()
        let ascent = CTFontGetAscent(font), descent = CTFontGetDescent(font)
        ctx.textPosition = CGPoint(x: padX, y: (h - ascent + descent) / 2)
        CTLineDraw(line, ctx)
        guard let image = ctx.makeImage() else {
            return nil
        }
        return (image, Double(w), Double(h))
    }
}

@MainActor
final class LabelEntities {
    struct Label {
        let entity: ModelEntity
        let text: String
        let lit: Bool
        let width: Double
        let height: Double
    }

    let root = Entity()
    var labels: [String: Label] = [:]
    var anchors: [String: Vectors.Vec3] = [:]

    func show(_ drawn: Pairs.Drawn, nodeRadius: Double, lit: Set<String> = []) {
        anchors = [:]
        for n in drawn.nodes {
            anchor(n, nodeRadius: nodeRadius)
            let on = lit.contains(n.id)
            if labels[n.id]?.text == n.id && labels[n.id]?.lit == on {
                continue
            }
            labels[n.id]?.entity.removeFromParent()
            guard let chip = LabelChip.image(n.id, lit: on),
                  let texture = try? TextureResource(image: chip.image, options: .init(semantic: .color)) else {
                labels[n.id] = nil
                continue
            }
            var material = UnlitMaterial(texture: texture)
            material.blending = .transparent(opacity: .init(floatLiteral: 1))
            material.readsDepth = false
            material.writesDepth = false
            let e = ModelEntity(mesh: .generatePlane(width: Float(chip.width), height: Float(chip.height)), materials: [material])
            e.components.set(ModelSortGroupComponent(group: Self.overlay, order: 0))
            root.addChild(e)
            labels[n.id] = Label(entity: e, text: n.id, lit: on, width: chip.width, height: chip.height)
        }
        for (id, l) in labels where anchors[id] == nil {
            l.entity.removeFromParent()
            labels[id] = nil
        }
    }

    func anchor(_ n: Pairs.DrawnNode, nodeRadius: Double) {
        anchors[n.id] = n.center.add(Vectors.Vec3(0, nodeRadius, 0))
    }

    func place(_ v: Camera.Viewpoint) {
        let b = Camera.basisFromViewpoint(v.pos, v.up)
        let eye = Camera.eyeOf(v)
        let turn = simd_quatf(simd_float3x3(SIMD3<Float>(b.refX), SIMD3<Float>(b.refY), SIMD3<Float>(b.pole)))
        for (id, l) in labels {
            guard let at = anchors[id] else {
                continue
            }
            let depth = at.sub(eye).dot(b.pole.scale(-1))
            l.entity.isEnabled = depth > 0
            let perPoint = depth / Camera.focalPixels
            l.entity.orientation = turn
            l.entity.scale = SIMD3(repeating: Float(perPoint))
            l.entity.position = SIMD3<Float>(at.add(b.refY.scale(perPoint * (LabelChip.gapAboveAnchor + l.height / 2))))
        }
    }

    static let overlay = ModelSortGroup(depthPass: nil)
}
