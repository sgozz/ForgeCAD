#include <metal_stdlib>
using namespace metal;

#include "ShaderTypes.h"

// MARK: - Vertex Output

struct VertexOut {
    float4 position [[position]];
    float3 worldPosition;
    float3 worldNormal;
    float2 texCoord;
    float3 eyeDirection;
    uint   objectID;
    float4 colorOverride;
};

// MARK: - Main Vertex Shader

vertex VertexOut vertex_main(
    const device Vertex* vertices       [[buffer(BufferIndexVertices)]],
    constant Uniforms&   uniforms       [[buffer(BufferIndexUniforms)]],
    uint                 vertexID       [[vertex_id]])
{
    Vertex in = vertices[vertexID];
    VertexOut out;

    float4 worldPos = uniforms.modelMatrix * float4(in.position, 1.0);
    out.worldPosition = worldPos.xyz;
    out.position = uniforms.projectionMatrix * uniforms.viewMatrix * worldPos;
    out.worldNormal = normalize((uniforms.normalMatrix * float4(in.normal, 0.0)).xyz);
    out.texCoord = in.texCoord;
    out.eyeDirection = normalize(uniforms.cameraPosition - worldPos.xyz);
    out.objectID = 0;
    out.colorOverride = float4(0);

    return out;
}

// MARK: - Instanced Vertex Shader

vertex VertexOut vertex_instanced(
    const device Vertex*       vertices    [[buffer(BufferIndexVertices)]],
    constant Uniforms&         uniforms    [[buffer(BufferIndexUniforms)]],
    const device InstanceData* instances   [[buffer(BufferIndexInstances)]],
    uint                       vertexID    [[vertex_id]],
    uint                       instanceID [[instance_id]])
{
    Vertex in = vertices[vertexID];
    InstanceData inst = instances[instanceID];
    VertexOut out;

    float4x4 modelMat = inst.modelMatrix;
    float4 worldPos = modelMat * float4(in.position, 1.0);
    float4x4 normalMat = transpose(float4x4(
        float4(modelMat[0].xyz, 0),
        float4(modelMat[1].xyz, 0),
        float4(modelMat[2].xyz, 0),
        float4(0, 0, 0, 1)
    ));

    out.worldPosition = worldPos.xyz;
    out.position = uniforms.projectionMatrix * uniforms.viewMatrix * worldPos;
    out.worldNormal = normalize((normalMat * float4(in.normal, 0.0)).xyz);
    out.texCoord = in.texCoord;
    out.eyeDirection = normalize(uniforms.cameraPosition - worldPos.xyz);
    out.objectID = inst.objectID;
    out.colorOverride = inst.colorOverride;

    return out;
}

// MARK: - PBR Fragment Shader

fragment float4 fragment_pbr(
    VertexOut            in        [[stage_in]],
    constant MaterialUniforms& material [[buffer(BufferIndexMaterial)]],
    constant Light*      lights    [[buffer(BufferIndexLights)]])
{
    float3 N = normalize(in.worldNormal);
    float3 V = normalize(in.eyeDirection);

    // Use color override if w > 0 (selection, highlight)
    float3 baseColor = in.colorOverride.w > 0.0
        ? in.colorOverride.xyz
        : material.baseColor;

    // Simple PBR-ish lighting (Blinn-Phong as baseline, upgrade to Cook-Torrance later)
    float3 ambient = baseColor * 0.15;
    float3 diffuse = float3(0);
    float3 specular = float3(0);

    // Support up to 4 lights
    for (int i = 0; i < 4; i++) {
        Light light = lights[i];
        if (light.intensity <= 0.0) continue;

        float3 L = normalize(light.position - in.worldPosition);
        float3 H = normalize(V + L);

        float NdotL = max(dot(N, L), 0.0);
        float NdotH = max(dot(N, H), 0.0);

        // Diffuse
        diffuse += baseColor * light.color * light.intensity * NdotL;

        // Specular (roughness-dependent shininess)
        float shininess = mix(256.0, 4.0, material.roughness);
        float spec = pow(NdotH, shininess);
        float specIntensity = mix(0.5, 0.04, material.roughness) * material.metallic;
        specular += light.color * light.intensity * spec * specIntensity;
    }

    float3 color = ambient + diffuse + specular + material.emissive;
    return float4(color, material.opacity);
}

// MARK: - Flat Color Fragment (for wireframe, edges, grid)

fragment float4 fragment_flat(
    VertexOut            in        [[stage_in]],
    constant MaterialUniforms& material [[buffer(BufferIndexMaterial)]])
{
    float3 color = in.colorOverride.w > 0.0
        ? in.colorOverride.xyz
        : material.baseColor;
    return float4(color, material.opacity);
}

// MARK: - Grid Fragment Shader

struct GridVertexOut {
    float4 position [[position]];
    float3 worldPosition;
    float  distanceFromCamera;
};

vertex GridVertexOut vertex_grid(
    const device Vertex* vertices    [[buffer(BufferIndexVertices)]],
    constant Uniforms&   uniforms    [[buffer(BufferIndexUniforms)]],
    uint                 vertexID    [[vertex_id]])
{
    Vertex in = vertices[vertexID];
    GridVertexOut out;

    float4 worldPos = uniforms.modelMatrix * float4(in.position, 1.0);
    out.worldPosition = worldPos.xyz;
    out.position = uniforms.projectionMatrix * uniforms.viewMatrix * worldPos;
    out.distanceFromCamera = length(uniforms.cameraPosition - worldPos.xyz);

    return out;
}

fragment float4 fragment_grid(GridVertexOut in [[stage_in]])
{
    // Procedural grid on XZ plane
    float2 coord = in.worldPosition.xz;

    // Major grid lines every 10 units
    float2 majorGrid = abs(fract(coord / 10.0 - 0.5) - 0.5) / fwidth(coord / 10.0);
    float majorLine = min(majorGrid.x, majorGrid.y);

    // Minor grid lines every 1 unit
    float2 minorGrid = abs(fract(coord - 0.5) - 0.5) / fwidth(coord);
    float minorLine = min(minorGrid.x, minorGrid.y);

    // Axis highlight
    float xAxis = abs(coord.y) / fwidth(coord.y);
    float zAxis = abs(coord.x) / fwidth(coord.x);

    // Fade with distance
    float fade = 1.0 - saturate(in.distanceFromCamera / 200.0);

    float4 color = float4(0.3, 0.3, 0.3, 0);  // default: transparent

    // Minor grid
    if (minorLine < 1.0) {
        color = float4(0.35, 0.35, 0.35, (1.0 - minorLine) * 0.3 * fade);
    }

    // Major grid
    if (majorLine < 1.0) {
        color = float4(0.45, 0.45, 0.45, (1.0 - majorLine) * 0.5 * fade);
    }

    // X axis (red)
    if (xAxis < 1.0) {
        color = float4(0.8, 0.2, 0.2, (1.0 - xAxis) * 0.8 * fade);
    }

    // Z axis (blue)
    if (zAxis < 1.0) {
        color = float4(0.2, 0.2, 0.8, (1.0 - zAxis) * 0.8 * fade);
    }

    return color;
}

// MARK: - Object ID Pass (for picking)

struct PickingOut {
    uint objectID [[color(0)]];
};

fragment PickingOut fragment_picking(VertexOut in [[stage_in]])
{
    PickingOut out;
    out.objectID = in.objectID;
    return out;
}

// MARK: - Edge Detection Post-Process (Sobel on depth/normal)

struct PostProcessVertexOut {
    float4 position [[position]];
    float2 texCoord;
};

vertex PostProcessVertexOut vertex_fullscreen(uint vertexID [[vertex_id]])
{
    // Full-screen triangle
    PostProcessVertexOut out;
    out.texCoord = float2((vertexID << 1) & 2, vertexID & 2);
    out.position = float4(out.texCoord * 2.0 - 1.0, 0.0, 1.0);
    out.texCoord.y = 1.0 - out.texCoord.y;  // flip Y for Metal
    return out;
}

fragment float4 fragment_edge_detect(
    PostProcessVertexOut in        [[stage_in]],
    texture2d<float>     colorTex  [[texture(0)]],
    texture2d<float>     depthTex  [[texture(1)]])
{
    constexpr sampler s(min_filter::nearest, mag_filter::nearest);

    float2 texelSize = 1.0 / float2(colorTex.get_width(), colorTex.get_height());

    // Sobel on depth
    float tl = depthTex.sample(s, in.texCoord + float2(-1, -1) * texelSize).r;
    float t  = depthTex.sample(s, in.texCoord + float2( 0, -1) * texelSize).r;
    float tr = depthTex.sample(s, in.texCoord + float2( 1, -1) * texelSize).r;
    float l  = depthTex.sample(s, in.texCoord + float2(-1,  0) * texelSize).r;
    float r  = depthTex.sample(s, in.texCoord + float2( 1,  0) * texelSize).r;
    float bl = depthTex.sample(s, in.texCoord + float2(-1,  1) * texelSize).r;
    float b  = depthTex.sample(s, in.texCoord + float2( 0,  1) * texelSize).r;
    float br = depthTex.sample(s, in.texCoord + float2( 1,  1) * texelSize).r;

    float gx = -tl - 2*l - bl + tr + 2*r + br;
    float gy = -tl - 2*t - tr + bl + 2*b + br;
    float edge = sqrt(gx*gx + gy*gy);

    float4 color = colorTex.sample(s, in.texCoord);

    // Darken edges
    float edgeStrength = saturate(edge * 50.0);
    color.rgb = mix(color.rgb, float3(0.1), edgeStrength * 0.8);

    return color;
}
