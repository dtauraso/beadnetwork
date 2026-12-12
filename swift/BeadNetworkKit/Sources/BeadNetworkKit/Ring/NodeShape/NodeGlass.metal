#include <metal_stdlib>
#include <RealityKit/RealityKit.h>
using namespace metal;

[[visible]]
void nodeGlass(realitykit::surface_parameters params)
{
    half4 glass = half4(params.uniforms().custom_parameter());
    params.surface().set_emissive_color(glass.rgb);
    params.surface().set_opacity(glass.a);
}
