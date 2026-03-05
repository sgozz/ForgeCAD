#ifndef ShaderTypes_h
#define ShaderTypes_h

#include <simd/simd.h>

// MARK: - Buffer Indices

typedef enum {
    BufferIndexVertices     = 0,
    BufferIndexUniforms     = 1,
    BufferIndexMaterial     = 2,
    BufferIndexLights       = 3,
    BufferIndexInstances    = 4,
} BufferIndex;

typedef enum {
    TextureIndexColor       = 0,
    TextureIndexNormal      = 1,
    TextureIndexDepth       = 2,
} TextureIndex;

// MARK: - Vertex

typedef struct {
    simd_float3 position;
    simd_float3 normal;
    simd_float2 texCoord;
} Vertex;

// MARK: - Per-Frame Uniforms

typedef struct {
    simd_float4x4 modelMatrix;
    simd_float4x4 viewMatrix;
    simd_float4x4 projectionMatrix;
    simd_float4x4 normalMatrix;        // transpose(inverse(modelView))
    simd_float3   cameraPosition;
    float         _pad0;
} Uniforms;

// MARK: - Material

typedef struct {
    simd_float3 baseColor;
    float       metallic;
    simd_float3 emissive;
    float       roughness;
    float       opacity;
    float       _pad0;
    float       _pad1;
    float       _pad2;
} MaterialUniforms;

// MARK: - Light

typedef struct {
    simd_float3 position;
    float       intensity;
    simd_float3 color;
    float       _pad0;
} Light;

// MARK: - Section Plane (for clipping)

typedef struct {
    simd_float3 origin;
    float       enabled;
    simd_float3 normal;
    float       _pad0;
} SectionPlane;

// MARK: - Per-Instance Data

typedef struct {
    simd_float4x4 modelMatrix;
    simd_float4   colorOverride;  // w=0 means use material color
    uint32_t      objectID;       // for picking
    uint32_t      _pad0;
    uint32_t      _pad1;
    uint32_t      _pad2;
} InstanceData;

#endif /* ShaderTypes_h */
