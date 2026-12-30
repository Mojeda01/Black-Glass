struct FrameData {
    float4x4 view;
    float4x4 proj;
    float4x4 invViewProj;
    float4x4 lightViewProj;
    float4 cameraPos;
    float4 debugParams;
    float4 iblParams;
    float4 lightDir;
    float4 shadowParams;
    float4 groundParams;
    float4 groundExtent;
    float4 groundBoxes[8];
    float4 effectParams;
    float4 passParams;
    float4 projParams;
};

struct FxPush {
    float4 params;
    float4 extra;
};

[[vk::push_constant]]
FxPush fx;

[[vk::binding(0, 0)]]
ConstantBuffer<FrameData> frame;

[[vk::binding(1, 0)]]
Sampler2D texA;

[[vk::binding(2, 0)]]
Sampler2D texB;

struct FullscreenOutput {
    float4 pos : SV_Position;
    float2 uv  : TEXCOORD0;
};

[shader("vertex")]
FullscreenOutput fullscreenVertex(uint vid : SV_VertexID)
{
    FullscreenOutput output;
    float2 uv = float2(float((vid << 1) & 2), float(vid & 2));
    output.uv = uv;
    output.pos = float4(uv * 2.0 - 1.0, 0.0, 1.0);
    return output;
}

static const float FAR_DEPTH = 1000.0;

float linearDepth(float depth)
{
    if (depth >= 1.0)
        return FAR_DEPTH;
    return min(frame.projParams.y / (depth + frame.projParams.x), FAR_DEPTH);
}

float interleavedGradient(float2 p)
{
    return frac(52.9829189 * frac(dot(p, float2(0.06711056, 0.00583715))));
}

float depthWeight(float a, float b)
{
    return saturate(1.0 - abs(a - b) / (0.1 * b + 0.05));
}

float sunVisibility(float3 lightNdc)
{
    float2 uv = lightNdc.xy * 0.5 + 0.5;
    if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0 || lightNdc.z < 0.0 || lightNdc.z > 1.0)
        return 1.0;
    return lightNdc.z <= texB.SampleLevel(uv, 0.0).r ? 1.0 : 0.0;
}

[shader("fragment")]
float4 shaftsFragment(FullscreenOutput input) : SV_Target
{
    float density = fx.params.x;
    float g = fx.params.y;
    float maxDistance = fx.params.z;
    int steps = int(fx.params.w + 0.5);

    float2 uv = (2.0 * floor(input.pos.xy) + 0.5) / frame.debugParams.zw;
    float depth = texA.SampleLevel(uv, 0.0).r;

    float4 world = mul(frame.invViewProj, float4(uv * 2.0 - 1.0, depth, 1.0));
    float3 ray = world.xyz / world.w - frame.cameraPos.xyz;
    float rayLength = max(length(ray), 1e-4);
    float3 dir = ray / rayLength;
    float reach = min(rayLength, maxDistance);
    float stepLength = reach / float(steps);

    float3 lightOrigin = mul(frame.lightViewProj, float4(frame.cameraPos.xyz, 1.0)).xyz;
    float3 lightStep = mul(frame.lightViewProj, float4(dir, 0.0)).xyz;

    float noise = interleavedGradient(input.pos.xy);
    float sum = 0.0;
    for (int i = 0; i < steps; i++)
    {
        float t = (float(i) + noise) * stepLength;
        sum += sunVisibility(lightOrigin + lightStep * t) * exp(-density * t);
    }

    float cosTheta = dot(dir, normalize(frame.lightDir.xyz));
    float base = max(1.0 + g * g - 2.0 * g * cosTheta, 1e-4);
    float phase = (1.0 - g * g) / (12.5663706 * base * sqrt(base));

    float radiance = frame.lightDir.w * frame.iblParams.z;
    float3 color = fx.extra.rgb * (radiance * phase * density * stepLength * sum);
    return float4(min(color, float3(60.0, 60.0, 60.0)), linearDepth(depth));
}

[shader("fragment")]
float4 shaftsBlurFragment(FullscreenOutput input) : SV_Target
{
    float2 size = fx.params.xy;
    float2 index = floor(input.pos.xy);
    float4 center = texA.SampleLevel((index + 0.5) / size, 0.0);

    float3 sum = float3(0.0, 0.0, 0.0);
    float weightSum = 0.0;
    for (int y = -2; y <= 2; y++)
    {
        for (int x = -2; x <= 2; x++)
        {
            float2 tap = clamp(index + float2(float(x), float(y)), float2(0.0, 0.0), size - 1.0);
            float4 value = texA.SampleLevel((tap + 0.5) / size, 0.0);
            float w = depthWeight(value.a, center.a);
            sum += value.rgb * w;
            weightSum += w;
        }
    }

    return float4(sum / max(weightSum, 1e-3), center.a);
}

[shader("fragment")]
float4 shaftsCompositeFragment(FullscreenOutput input) : SV_Target
{
    float2 size = fx.params.xy;
    float L0 = linearDepth(texB.SampleLevel(input.uv, 0.0).r);

    float2 position = (input.pos.xy - 0.5) * 0.5;
    float2 base = floor(position);
    float2 blend = position - base;

    float3 sum = float3(0.0, 0.0, 0.0);
    float weightSum = 0.0;
    for (int y = 0; y <= 1; y++)
    {
        for (int x = 0; x <= 1; x++)
        {
            float2 tap = min(base + float2(float(x), float(y)), size - 1.0);
            float4 value = texA.SampleLevel((tap + 0.5) / size, 0.0);
            float spatial = (x == 0 ? 1.0 - blend.x : blend.x) * (y == 0 ? 1.0 - blend.y : blend.y);
            float w = spatial * (depthWeight(value.a, L0) + 1e-3);
            sum += value.rgb * w;
            weightSum += w;
        }
    }

    return float4(sum / max(weightSum, 1e-6) * fx.params.z, 1.0);
}
