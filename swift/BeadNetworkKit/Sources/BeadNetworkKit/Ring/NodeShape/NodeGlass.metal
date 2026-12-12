#include <metal_stdlib>
#include <RealityKit/RealityKit.h>
using namespace metal;

[[visible]]
void nodeGlass(realitykit::surface_parameters params)
{
    half3 tint = half3(params.material_constants().base_color_tint());
    float3 n = normalize(params.geometry().normal());
    float3 v = normalize(params.geometry().view_direction());
    float3 up = float3(0.0, 1.0, 0.0) - v * v.y;
    up = length(up) > 1e-3 ? normalize(up) : float3(0.0, 0.0, 1.0);
    float3 right = normalize(cross(up, v));
    float facing = saturate(abs(dot(n, v)));
    float fresnel = pow(1.0 - facing, 4.0);
    float3 l = normalize(v + 0.9 * up - 0.7 * right);
    float glint = pow(saturate(dot(n, normalize(l + v))), 160.0);
    float sheen = pow(saturate(dot(n, normalize(v + 0.6 * up - 0.5 * right))), 40.0);
    float shade = saturate(dot(n, normalize(-up + right)));
    half3 cool = tint * half3(0.62, 0.7, 0.82);
    params.surface().set_base_color(mix(tint, cool, half(saturate(0.75 + fresnel + 0.6 * shade - sheen))));
    params.surface().set_emissive_color(half3(3.0 * glint + 0.6 * sheen));
    params.surface().set_roughness(1.0);
    params.surface().set_metallic(0.0);
    params.surface().set_specular(0.0);
    params.surface().set_clearcoat(0.0);
    params.surface().set_clearcoat_roughness(0.02);
    params.surface().set_opacity(half(saturate(0.12 + 0.35 * fresnel + 0.35 * shade * shade + 0.5 * sheen + glint)));
}
