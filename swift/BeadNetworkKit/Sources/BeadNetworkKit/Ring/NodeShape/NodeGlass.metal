#include <metal_stdlib>
#include <RealityKit/RealityKit.h>
using namespace metal;

[[visible]]
void nodeGlass(realitykit::surface_parameters params)
{
    half4 glass = half4(params.uniforms().custom_parameter());
    params.surface().set_emissive_color(glass.rgb);
    float facing = abs(dot(normalize(params.geometry().normal()), normalize(params.geometry().view_direction())));
    params.surface().set_opacity(facing < 0.392 ? half(0) : glass.a);
}
