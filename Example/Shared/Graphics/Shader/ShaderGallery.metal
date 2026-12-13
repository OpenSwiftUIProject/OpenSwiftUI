#include <metal_stdlib>

#if OPENSWIFTUI
#include <OpenSwiftUI_Metal.h>
using OpenSwiftUI::Layer;
#else
#include <SwiftUI/SwiftUI_Metal.h>
using SwiftUI::Layer;
#endif

using namespace metal;

static float galleryHash(float2 p) {
    p = fract(p * float2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

static float galleryNoise(float2 p) {
    float2 i = floor(p);
    float2 f = fract(p);
    float2 u = f * f * (3.0 - 2.0 * f);
    float a = galleryHash(i);
    float b = galleryHash(i + float2(1, 0));
    float c = galleryHash(i + float2(0, 1));
    float d = galleryHash(i + float2(1, 1));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

static float galleryFBM(float2 p) {
    float value = 0.0;
    float amplitude = 0.5;
    for (int i = 0; i < 5; i++) {
        value += amplitude * galleryNoise(p);
        p = p * 2.03 + float2(17.3, 9.1);
        amplitude *= 0.5;
    }
    return value;
}

[[ stitchable ]] half4 aurora(float2 position, float4 bounds, float time) {
    float2 uv = (position - bounds.xy) / max(bounds.zw, float2(1));
    float2 p = (uv - 0.5) * float2(bounds.z / max(bounds.w, 1.0), 1.0);

    float2 q = float2(galleryFBM(p * 1.5 + float2(0.0, time * 0.11)),
                      galleryFBM(p * 1.5 + float2(5.2, -time * 0.09)));
    float2 r = float2(galleryFBM(p * 1.9 + 3.0 * q + float2(1.7, 9.2) + 0.16 * time),
                      galleryFBM(p * 1.9 + 3.0 * q + float2(8.3, 2.8) - 0.13 * time));
    float f = galleryFBM(p * 2.0 + 3.2 * r);

    float3 deep = float3(0.015, 0.008, 0.05);
    float3 violet = float3(0.31, 0.04, 0.78);
    float3 blue = float3(0.30, 0.52, 1.0);
    float3 pink = float3(0.93, 0.42, 0.98);

    float3 color = mix(deep, violet, smoothstep(0.10, 0.62, f));
    color = mix(color, blue, smoothstep(0.30, 0.85, length(q)) * 0.75);
    color = mix(color, pink, smoothstep(0.38, 0.80, r.x) * 0.85);
    color += 0.9 * pow(f, 3.0) * float3(0.8, 0.7, 1.0);
    color *= 1.25 - 0.45 * dot(p, p);
    return half4(half3(saturate(color)), 1);
}

[[ stitchable ]] half4 sheen(float2 position, half4 color, float4 bounds, float time) {
    float2 uv = (position - bounds.xy) / max(bounds.zw, float2(1));
    float sweep = fract(time * 0.3) * 2.4 - 0.7;
    float band = uv.x + (uv.y - 0.5) * 0.45 - sweep;
    float shine = exp(-band * band * 34.0);
    float3 rainbow = 0.5 + 0.5 * cos(6.28318 * (uv.x * 1.1 + uv.y * 0.6 + time * 0.12 + float3(0.0, 0.33, 0.67)));
    half3 tinted = mix(color.rgb, half3(rainbow) * color.a, half(0.14 + 0.5 * shine));
    half3 lit = tinted + half3(shine * 0.35) * color.a;
    return half4(lit, color.a);
}

[[ stitchable ]] float2 flag(float2 position, float4 bounds, float time, float amplitude) {
    float x = saturate((position.x - bounds.x) / max(bounds.z, 1.0));
    float y = (position.y - bounds.y) / max(bounds.w, 1.0);
    float phase = x * 7.0 - time * 3.2 + y * 1.4;
    float wave = sin(phase) + 0.45 * sin(phase * 2.1 + 1.3);
    return position + float2(cos(phase) * amplitude * 0.25 * x, wave * amplitude * x);
}

[[ stitchable ]] half4 ripple(float2 position, Layer layer, float2 origin, float time,
                              float amplitude, float frequency, float decay, float speed) {
    float distance = length(position - origin);
    float local = max(0.0, time - distance / speed);
    float amount = amplitude * sin(frequency * local) * exp(-decay * local);
    float2 direction = distance > 0.001 ? (position - origin) / distance : float2(0);
    half4 color = layer.sample(position + amount * direction);
    color.rgb += half(0.28 * amount / max(amplitude, 0.001)) * color.a;
    return color;
}

[[ stitchable ]] half4 glitch(float2 position, Layer layer, float4 bounds, float time, float strength) {
    float y = (position.y - bounds.y) / max(bounds.w, 1.0);
    float row = floor(y * 28.0);
    float burst = step(0.82, galleryHash(float2(row, floor(time * 9.0))));
    float shift = (galleryHash(float2(row * 1.7, floor(time * 14.0))) - 0.5) * 2.0 * burst * strength * 3.0;
    float split = strength * (0.4 + 0.6 * abs(sin(time * 2.3)));
    float2 p = position + float2(shift, 0);
    half4 center = layer.sample(p);
    half4 left = layer.sample(p - float2(split, 0));
    half4 right = layer.sample(p + float2(split, 0));
    half scan = half(0.92 + 0.08 * sin(position.y * 3.14159));
    half alpha = max(center.a, max(left.a, right.a));
    return half4(left.r * scan, center.g * scan, right.b * scan, alpha);
}

[[ stitchable ]] half4 lens(float2 position, Layer layer, float2 center, float radius, float power) {
    float2 offset = position - center;
    float distance = length(offset);
    if (distance >= radius) {
        return layer.sample(position);
    }
    float t = distance / radius;
    float bend = 1.0 - power * (1.0 - t * t);
    half4 color = layer.sample(center + offset * bend);
    float rim = smoothstep(0.82, 1.0, t);
    color.rgb += half(0.22 * rim) * color.a;
    color.rgb += half(0.10 * (1.0 - t)) * color.a;
    return color;
}

[[ stitchable ]] half4 dissolve(float2 position, half4 color, float progress) {
    float n = galleryFBM(position * 0.012) * 0.86 + galleryNoise(position * 0.09) * 0.14;
    float threshold = progress * 1.1 - 0.05;
    float keep = smoothstep(threshold, threshold + 0.008, n);
    float edge = (1.0 - smoothstep(threshold, threshold + 0.10, n)) * keep;
    half3 ember = half3(1.0, 0.38, 0.06) * half(edge) + half3(1.0, 0.86, 0.5) * half(pow(edge, 5.0));
    half3 rgb = mix(color.rgb * half(1.0 - 0.75 * edge), ember * color.a, half(saturate(edge * 1.3)));
    return half4(rgb * half(keep), color.a * half(keep));
}

static float galleryOrbDistance(float3 p, float time) {
    float d = length(p) - 0.82;
    d += 0.085 * sin(4.2 * p.x + time * 1.3) * sin(4.0 * p.y + time * 1.1) * sin(4.4 * p.z + time * 0.9);
    d += 0.04 * sin(7.0 * p.y - time * 1.7 + 2.0 * p.x);
    return d;
}

[[ stitchable ]] half4 orb(float2 position, float4 bounds, float time) {
    float2 uv = (position - bounds.xy - 0.5 * bounds.zw) / max(min(bounds.z, bounds.w), 1.0) * 2.0;
    uv.y = -uv.y;
    float3 origin = float3(0, 0, 2.7);
    float3 ray = normalize(float3(uv, -1.9));

    float travel = 0.0;
    bool hit = false;
    for (int i = 0; i < 56; i++) {
        float d = galleryOrbDistance(origin + ray * travel, time);
        if (d < 0.002) {
            hit = true;
            break;
        }
        travel += d * 0.8;
        if (travel > 6.0) {
            break;
        }
    }

    float halo = exp(-2.6 * max(length(uv) - 0.78, 0.0));
    float3 color = float3(0.02, 0.012, 0.05) + float3(0.38, 0.16, 0.95) * halo * 0.42;
    if (hit) {
        float3 p = origin + ray * travel;
        float2 e = float2(0.003, 0);
        float3 normal = normalize(float3(
            galleryOrbDistance(p + e.xyy, time) - galleryOrbDistance(p - e.xyy, time),
            galleryOrbDistance(p + e.yxy, time) - galleryOrbDistance(p - e.yxy, time),
            galleryOrbDistance(p + e.yyx, time) - galleryOrbDistance(p - e.yyx, time)));
        float3 light = normalize(float3(0.55, 0.75, 0.8));
        float diffuse = saturate(dot(normal, light));
        float fresnel = pow(1.0 - saturate(dot(normal, -ray)), 2.6);
        float specular = pow(saturate(dot(reflect(-light, normal), -ray)), 48.0);
        float band = 0.5 + 0.5 * sin(3.2 * normal.y + 2.1 * normal.x + 0.5 * time);
        float3 base = mix(float3(0.33, 0.03, 0.85), float3(0.30, 0.55, 1.0), band);
        base = mix(base, float3(0.96, 0.42, 0.95), smoothstep(0.55, 1.0, 0.5 + 0.5 * sin(4.0 * normal.x - 1.7 * normal.z + 0.7 * time)));
        color = base * (0.22 + 0.78 * diffuse) + fresnel * float3(1.0, 0.70, 1.0) * 0.95 + specular;
    }
    return half4(half3(saturate(color)), 1);
}
