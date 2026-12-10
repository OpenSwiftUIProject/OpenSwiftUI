#include <metal_stdlib>

#if OPENSWIFTUI
#include <OpenSwiftUI_Metal.h>
using OpenSwiftUI::Layer;
#else
#include <SwiftUI/SwiftUI_Metal.h>
using SwiftUI::Layer;
#endif

using namespace metal;

[[ stitchable ]] half4 exampleGradient(float2 position, float4 bounds) {
    float2 uv = saturate((position - bounds.xy) / max(bounds.zw, float2(1)));
    return half4(half(uv.x), half(uv.y), half(1 - uv.x), 1);
}

[[ stitchable ]] half4 exampleTint(float2 position, half4 color, half4 tint) {
    return half4(mix(color.rgb, tint.rgb * color.a, half(0.55)), color.a);
}

[[ stitchable ]] float2 exampleWave(float2 position, float amplitude) {
    return position + float2(sin(position.y * 0.15) * amplitude, 0);
}

[[ stitchable ]] half4 exampleChannelShift(float2 position, Layer layer, float offset) {
    half4 center = layer.sample(position);
    half4 left = layer.sample(position - float2(offset, 0));
    half4 right = layer.sample(position + float2(offset, 0));
    return half4(left.r, center.g, right.b, max(center.a, max(left.a, right.a)));
}
