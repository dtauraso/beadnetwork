import MetalKit
import SwiftUI

@MainActor struct FieldMetal {
    let model: WaveModel

    func makeCoordinator() -> FieldRenderer { FieldRenderer(model: model) }

    func make(_ renderer: FieldRenderer) -> MTKView {
        let view = MTKView(frame: .zero, device: renderer.device)
        view.colorPixelFormat = .bgra8Unorm
        view.preferredFramesPerSecond = 60
        view.delegate = renderer
        return view
    }
}

#if canImport(UIKit)
extension FieldMetal: @MainActor UIViewRepresentable {
    func makeUIView(context: Context) -> MTKView {
        let view = make(context.coordinator)
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ view: MTKView, context: Context) {}
}
#else
extension FieldMetal: @MainActor NSViewRepresentable {
    func makeNSView(context: Context) -> MTKView { make(context.coordinator) }

    func updateNSView(_ view: MTKView, context: Context) {}
}
#endif

struct FieldUniforms {
    var s0: SIMD2<Float>
    var s1: SIMD2<Float>
    var k: Float
    var phi: Float
    var t: Float
    var a1: Float
    var mode: Float
    var scale: Float
}

@MainActor final class FieldRenderer: NSObject, MTKViewDelegate {
    let model: WaveModel
    let device: MTLDevice
    let queue: MTLCommandQueue
    let pipeline: MTLRenderPipelineState
    var last: CFTimeInterval?

    init(model: WaveModel) {
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue() else {
            preconditionFailure("FieldRenderer.init: no Metal device or command queue, so the waves tab cannot draw its field")
        }
        do {
            let library = try device.makeLibrary(source: FieldShader.source, options: nil)
            let d = MTLRenderPipelineDescriptor()
            d.vertexFunction = library.makeFunction(name: "fieldVertex")
            d.fragmentFunction = library.makeFunction(name: "fieldFragment")
            d.colorAttachments[0].pixelFormat = .bgra8Unorm
            pipeline = try device.makeRenderPipelineState(descriptor: d)
        } catch {
            preconditionFailure("FieldRenderer.init: the field shader did not compile: \(error)")
        }
        self.model = model
        self.device = device
        self.queue = queue
    }

    nonisolated func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    nonisolated func draw(in view: MTKView) {
        MainActor.assumeIsolated { render(view) }
    }

    private func render(_ view: MTKView) {
        let now = CACurrentMediaTime()
        model.advance(last.map { now - $0 } ?? 0)
        last = now
        guard model.sources.count == 2, let pass = view.currentRenderPassDescriptor, let drawable = view.currentDrawable,
              let buffer = queue.makeCommandBuffer(), let encoder = buffer.makeRenderCommandEncoder(descriptor: pass) else {
            return
        }
        let s = model.sources
        var u = FieldUniforms(
            s0: SIMD2(Float(s[0].x), Float(s[0].y)), s1: SIMD2(Float(s[1].x), Float(s[1].y)),
            k: Float(model.k), phi: Float(model.phi), t: Float(model.t), a1: Float(model.ratio),
            mode: model.mode.shaderValue, scale: Float(view.bounds.width > 0 ? view.drawableSize.width / view.bounds.width : 1))
        encoder.setRenderPipelineState(pipeline)
        encoder.setFragmentBytes(&u, length: MemoryLayout<FieldUniforms>.stride, index: 0)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        encoder.endEncoding()
        buffer.present(drawable)
        buffer.commit()
    }
}
