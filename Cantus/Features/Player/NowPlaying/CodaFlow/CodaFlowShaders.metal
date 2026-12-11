// 流动封面背景（Coda 风格）。
// 移植自 Coda（github.com/Wow-CaiCai/Coda，GPL-3.0 / AGPL-3.0）的
// NowPlayingFluidBackground.swift 中的 artworkFlowFragment，原实现本身参考 MeloX。
// 改为 SwiftUI colorEffect 的 stitchable 函数：封面纹理已在 CPU 端缩小并高斯模糊。
#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

namespace codaflow {

struct Uniforms {
    float2 size;
    float time;
    float darkness;
    float energy;
    float pulse;
    float4 bandsLow;
    float2 bandsHigh;
    float melodyPulse;
    float melody;
    float detail;
    float saturation;
};

inline float2 rotatePoint(float2 p, float angle) {
    float s = sin(angle), c = cos(angle);
    return float2(c * p.x + s * p.y, c * p.y - s * p.x);
}

inline float lowSwell(thread const Uniforms &u) {
    return u.bandsLow.x * 0.6 + u.bandsLow.y * 0.4;
}

inline float3 sampleImage(texture2d<half> image, float2 uv) {
    constexpr sampler s(coord::normalized, address::clamp_to_edge, filter::linear);
    return float3(image.sample(s, uv).rgb);
}

/// 颜色只来自这里：几层独立慢转的封面，露出同一张封面的不同区域。
inline float3 coverLayers(texture2d<half> image, float2 uv, thread const Uniforms &u) {
    float2 point = (uv - 0.5) * u.size;
    float side = max(u.size.x, u.size.y);
    float t = u.time;
    float zoom = 1.0 + u.energy * 0.02 + lowSwell(u) * 0.053 + u.pulse * 0.06 + u.melodyPulse * 0.03;
    float2 base = rotatePoint(point, t * 0.065) / (length(u.size) * zoom) + 0.5;
    float3 color = sampleImage(image, base);
    for (uint i = 1; i < 3; ++i) {
        float fi = float(i);
        float angle = i == 1 ? -t * 0.085 + 1.7 : t * 0.055 + 3.8;
        float2 offset = i == 1 ? float2(-0.36, -0.27) : float2(0.32, 0.30);
        offset += float2(sin(t * 0.09 + fi), cos(t * 0.07 + fi)) * (0.12 + u.melody * 0.045);
        float2 sampleUV = rotatePoint(point / (side * zoom) - offset, angle) + 0.5;
        float edge = min(min(sampleUV.x, sampleUV.y), min(1.0 - sampleUV.x, 1.0 - sampleUV.y));
        float alpha = smoothstep(0.0, 0.24, edge) * 0.78;
        color = mix(color, sampleImage(image, sampleUV), alpha);
    }
    return color;
}

constant float2 spotHome[6] = {
    float2(0.24, 0.82), float2(0.78, 0.76), float2(0.30, 0.48),
    float2(0.72, 0.42), float2(0.46, 0.20), float2(0.82, 0.14)
};
constant float spotRadius[6] = { 0.60, 0.54, 0.46, 0.42, 0.37, 0.32 };
constant float spotLens[6] = { 0.413, 0.387, 0.333, 0.32, 0.307, 0.307 };
constant float spotTwist[6] = { 0.336, -0.304, 0.288, -0.288, 0.304, -0.32 };

inline float spotLevel(uint i, thread const Uniforms &u) {
    return i < 4 ? u.bandsLow[i] : u.bandsHigh[i - 4];
}

inline float2 spotCenter(uint i, float level, thread const Uniforms &u) {
    float phase = float(i) * 1.7;
    float2 outward = normalize(spotHome[i] - 0.5);
    return spotHome[i] + float2(sin(u.time * 0.07 + phase), cos(u.time * 0.06 + phase * 1.3)) * 0.07
        + outward * level * 0.12;
}

/// 每个频段一个柔和的透镜：只弯曲画面，不改颜色。
inline float2 spotLensUV(float2 screenUV, thread const Uniforms &u) {
    float2 aspect = u.size / min(u.size.x, u.size.y);
    float2 shift = float2(0.0);
    float pull = 0.0;
    for (uint i = 0; i < 6; ++i) {
        float level = spotLevel(i, u);
        if (level < 0.001) continue;
        float2 delta = (screenUV - spotCenter(i, level, u)) * aspect;
        float2 local = rotatePoint(delta, u.time * 0.05 + float(i) * 1.1);
        local *= float2(1.0 / (1.0 + level * 0.60), 1.0 + level * 0.20);
        float radius = spotRadius[i] * (0.9 + level * 0.15);
        float falloff = exp(-dot(local, local) / (radius * radius)) * level;
        float2 twisted = rotatePoint(delta, spotTwist[i] * falloff);
        float weight = falloff * spotLens[i];
        shift += (twisted * (1.0 - weight) - delta) / aspect;
        pull += weight;
    }
    return screenUV + shift * min(1.0, 0.44 / max(pull, 0.001));
}

inline float3 artworkComposition(texture2d<half> image, float2 lensUV, float2 flowUV, thread const Uniforms &u) {
    float3 flow = coverLayers(image, flowUV, u);
    float2 imageSize = float2(image.get_width(), image.get_height());
    float shortSide = min(u.size.x, u.size.y);
    float2 motifSize = imageSize / max(imageSize.x, imageSize.y) * shortSide * 1.42;
    float wide = smoothstep(1.0, 1.6, u.size.x / u.size.y);
    float2 center = float2(mix(0.5, 0.65, wide), 0.48);
    float t = u.time;
    float2 drift = float2(sin(t * 0.27) * 0.085, sin(t * 0.21) * 0.055) * shortSide;
    float tilt = sin(t * 0.19) * 0.11;
    float breathing = 1.0 + u.energy * 0.013 + lowSwell(u) * 0.06 + u.pulse * 0.027;
    float2 point = (lensUV - center) * u.size - drift;
    float2 motifUV = rotatePoint(point, tilt) / (motifSize * breathing) + 0.5;
    float2 margin = min(motifUV, 1.0 - motifUV);
    float2 feather = smoothstep(float2(0.0), float2(0.18), margin);
    return mix(flow, sampleImage(image, motifUV), 0.54 * feather.x * feather.y);
}

} // namespace codaflow

[[ stitchable ]]
half4 codaArtworkFlow(
    float2 position,
    half4 sourceColor,
    float2 size,
    texture2d<half> artwork,
    float4 motion,      // time, darkness, energy, pulse
    float4 bandsLow,    // bands 0–3
    float4 bandsHigh,   // band 4, band 5, melody, detail
    float4 extra        // melodyPulse, saturation, renderScale, 0
) {
    using namespace codaflow;
    Uniforms u;
    u.size = max(size, float2(1.0));
    u.time = motion.x;
    u.darkness = motion.y;
    u.energy = motion.z;
    u.pulse = motion.w;
    u.bandsLow = bandsLow;
    u.bandsHigh = bandsHigh.xy;
    u.melody = bandsHigh.z;
    u.detail = bandsHigh.w;
    u.melodyPulse = extra.x;
    u.saturation = extra.y;

    float2 screenUV = position / u.size;
    float2 lensUV = spotLensUV(screenUV, u);
    float2 uv = lensUV;
    float2 p = uv - 0.5;
    float t = u.time;
    float fold = 0.065 + u.energy * 0.02 + lowSwell(u) * 0.08
        + u.pulse * 0.06 + u.melody * 0.04 + u.melodyPulse * 0.028;
    uv += float2(sin(p.y * 7.0 + t * 0.31), cos(p.x * 6.0 - t * 0.27)) * (u.detail * 0.008);
    uv += float2(sin(p.y * 4.8 + t * 0.13), cos(p.x * 4.1 - t * 0.11)) * fold;
    uv = rotatePoint(uv - 0.5, sin(t * 0.10) * 0.13 + u.pulse * 0.04) * 0.84 + 0.5;

    float3 color = artworkComposition(artwork, lensUV, uv, u);
    float luminance = dot(color, float3(0.299, 0.587, 0.114));
    // Coda 原值 1.65 倍饱和；设置里的饱和度滑杆在此基础上再乘。
    color = clamp(luminance + (color - luminance) * 1.65 * u.saturation, 0.0, 1.0);
    color *= mix(0.98, 0.73, u.darkness);
    float peak = max(color.r, max(color.g, color.b));
    float brightness = dot(color, float3(0.299, 0.587, 0.114));
    float colorAllowance = 0.65 * (1.0 - u.darkness);
    float highlight = mix(peak, brightness, colorAllowance);
    float ceiling = mix(0.80, 0.68, u.darkness);
    color *= min(1.0, ceiling / max(highlight, 0.001));
    float lightBottomShade = smoothstep(0.55, 1.0, screenUV.y) * 0.05;
    float darkBottomShade = smoothstep(0.15, 1.0, screenUV.y) * 0.14;
    float bottomShade = mix(lightBottomShade, darkBottomShade, u.darkness);
    float edgeShade = smoothstep(0.28, 0.75, length(screenUV - 0.5)) * (0.10 * u.darkness);
    color *= 1.0 - bottomShade - edgeShade;
    float noise = fract(52.9829189 * fract(dot(position * extra.z,
        float2(0.06711056, 0.00583715)))) - 0.5;
    color = clamp(max(color, 0.015) + noise / 255.0, 0.0, 1.0);
    return half4(half3(color), 1.0h);
}
