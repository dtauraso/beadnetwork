#include <metal_stdlib>
#include <RealityKit/RealityKit.h>
using namespace metal;

[[visible]]
void nodeGlass(realitykit::surface_parameters params)
{
    half3 tint = half3(params.material_constants().base_color_tint());
    half alpha = half(0.52);
    params.surface().set_emissive_color(tint * half(0.84) * alpha);
    params.surface().set_opacity(alpha);
}
