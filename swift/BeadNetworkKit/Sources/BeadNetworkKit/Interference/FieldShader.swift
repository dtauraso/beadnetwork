enum FieldShader {
    static let source = """
    #include <metal_stdlib>
    using namespace metal;

    struct Uniforms { float2 s0; float2 s1; float k; float phi; float t; float a1; float mode; float scale; };
    struct Fragment { float4 position [[position]]; };

    vertex Fragment fieldVertex(uint id [[vertex_id]]) {
        float2 corners[3] = { float2(-1, -1), float2(3, -1), float2(-1, 3) };
        Fragment f;
        f.position = float4(corners[id], 0, 1);
        return f;
    }

    float falloff(float r) { return rsqrt(r / 20.0 + 1.0); }

    float wrap(float x, float y) { return x - y * floor(x / y); }

    float3 diverging(float v) {
        float3 neg = float3(0.05, 0.35, 0.95);
        float3 pos = float3(1.00, 0.55, 0.12);
        float3 mid = float3(0.02, 0.03, 0.06);
        float a = smoothstep(0.0, 1.0, abs(v));
        float3 c = mix(mid, v > 0.0 ? pos : neg, a);
        return c + float3(pow(abs(v), 4.0) * 0.6);
    }

    float3 inferno(float t) {
        t = clamp(t, 0.0, 1.0);
        float3 c0 = float3(0.0002189, 0.0016510, -0.0194808);
        float3 c1 = float3(0.1065134, 0.5639564, 3.9327123);
        float3 c2 = float3(11.6024931, -3.9728531, -15.9423941);
        float3 c3 = float3(-41.7039959, 17.4363988, 44.3541452);
        float3 c4 = float3(77.1629356, -33.4023589, -81.8073092);
        float3 c5 = float3(-71.3194283, 32.6260642, 73.2095198);
        float3 c6 = float3(25.1311262, -12.2426658, -23.0703250);
        return c0 + t * (c1 + t * (c2 + t * (c3 + t * (c4 + t * (c5 + t * c6)))));
    }

    fragment float4 fieldFragment(Fragment in [[stage_in]], constant Uniforms &u [[buffer(0)]]) {
        float2 q = in.position.xy / u.scale;
        float r0 = length(q - u.s0), r1 = length(q - u.s1);
        float a0 = falloff(r0), a1 = u.a1 * falloff(r1);
        float norm = max(1.0 + u.a1, 1e-3);
        float front = u.t / u.k;
        a0 *= 1.0 - smoothstep(front - 2.0, front, r0);
        a1 *= 1.0 - smoothstep(front - 2.0, front, r1);
        float I = a0 * a0 + a1 * a1 + 2.0 * a0 * a1 * cos(u.k * (r1 - r0) + u.phi);
        float3 col;
        if (u.mode < 0.5) {
            float v = (a0 * cos(u.k * r0 - u.t) + a1 * cos(u.k * r1 - u.t + u.phi)) / norm;
            col = diverging(clamp(v * 1.6, -1.0, 1.0));
        } else if (u.mode < 1.5) {
            col = inferno(pow(I / (norm * norm), 0.7));
        } else {
            const float TAU = 6.2831853;
            float d0 = abs(wrap(u.k * r0 - u.t + 3.1415927, TAU) - 3.1415927) / u.k * u.scale;
            float d1 = abs(wrap(u.k * r1 - u.t + u.phi + 3.1415927, TAU) - 3.1415927) / u.k * u.scale;
            float w = 0.6 * u.scale;
            float l0 = (1.0 - smoothstep(w * 0.5, w * 1.5, d0)) * min(1.0, a0 * 1.6);
            float l1 = (1.0 - smoothstep(w * 0.5, w * 1.5, d1)) * min(1.0, a1 * 1.6);
            col = inferno(pow(I / (norm * norm), 0.7)) * 0.2;
            col += float3(0.25, 0.85, 1.0) * l0 * 0.5;
            col += float3(1.0, 0.35, 0.8) * l1 * 0.5;
            col += float3(1.0) * l0 * l1 * 0.2;
            col = min(col, float3(0.75));
        }
        return float4(col, 1.0);
    }
    """
}
