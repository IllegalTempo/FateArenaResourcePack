#version 450
#extension GL_KHR_shader_subgroup_basic : require
#extension GL_KHR_shader_subgroup_ballot : require

#include <minecraft:dynamictransforms.glsl>
#include <minecraft:projection.glsl>

// Keep the vanilla outline vertex format. Normals and item tint are not supplied by this pass.
layout(location = 0) in vec3 Position;
layout(location = 1) in vec4 Color;
layout(location = 2) in vec2 UV0;
uniform sampler2D Sampler0;

layout(location = 0) out vec4 vertexColor;
layout(location = 1) out vec2 texCoord;
layout(location = 2) out vec2 texCoord2;
layout(location = 3) out float transition;
layout(location = 4) out float ocCarrierFailure;
layout(location = 5) flat out int isCustom;

// Static models need no additional uniform buffers beyond vanilla's outline pipeline.
const float GameTime = 0.0;
const vec2 ScreenSize = vec2(1.0);
vec3 Pos;
vec3 Normal;
vec3 ocSmoothNormal;
vec4 overlayColor;
int isGUI;
int isHand;
int noshadow;
int ocSkin;

#include <minecraft:objmc_tools.glsl>
#define OC_REPEATED_ITEM_CARRIER
#define NO_CARDINAL_LIGHTING
#ifdef VULKAN
#define OBJMC_INSTANCE_ID gl_InstanceIndex
#else
#define OBJMC_INSTANCE_ID gl_InstanceID
#endif
#include <minecraft:objmc_mesh_carrier.glsl>

void main() {
    vertexColor = Color;
    texCoord = UV0;
    texCoord2 = UV0;
    transition = 0.0;
    ocCarrierFailure = 0.0;
    isCustom = 0;
    isGUI = 0;
    isHand = 0;
    noshadow = 0;
    ocSkin = 0;
    overlayColor = vec4(1.0);
    ocSmoothNormal = vec3(0.0);
    Pos = Position;
    Normal = vec3(0.0, 0.0, -1.0);
    gl_Position = ProjMat * ModelViewMat * vec4(Pos, 1.0);

    ivec2 outlineAtlasSize = textureSize(Sampler0, 0);
    ivec2 pixel = ivec2(UV0 * vec2(outlineAtlasSize));
    ivec4 encoded = ivec4(texelFetch(Sampler0, pixel, 0) * 255.0 + 0.5);
    ivec2 offset = ivec2(encoded.r * 256 + encoded.g, encoded.b * 256 + encoded.a);
    ivec2 origin = pixel - offset;
    if (any(lessThan(origin, ivec2(0))) || any(greaterThanEqual(origin + ivec2(15, 1), outlineAtlasSize))) return;
    ivec4 outlineMarker = ivec4(texelFetch(Sampler0, origin, 0) * 255.0 + 0.5);
    if (any(notEqual(outlineMarker, ivec4(12, 34, 56, 255)))) return;

    // Outline Color is the scoreboard color, not the model's animation control word.
    // Leave animated models on their existing path rather than decode the wrong pose.
    ivec4 frames = getmeta(origin, 3);
    if (frames.r * 65536 + frames.g * 256 + frames.b > 1 || frames.a > 1) return;
    ivec4 textureFlags = ivec4(texelFetch(Sampler0, origin + ivec2(5, 1), 0) * 255.0 + 0.5);
    if (textureFlags.g > 0) return;

    vec3 points[4];
    vec2 texels[4];
    ivec4 meshSize = getmeta(origin, 1);
    if (!oc_read_mesh_carrier(Pos, UV0, origin, offset, meshSize.r * 256 + meshSize.g, points, texels)) {
        ocCarrierFailure = 1.0;
        return;
    }
    vec3 normal = cross(points[0] - points[1], points[0] - points[3]);
    if (dot(normal, normal) < 1.0e-20) { ocCarrierFailure = 1.0; return; }
    Normal = normalize(normal);

    // Reuse the exact installed decoder, including display rotation and nonuniform scale.
    // White is neutral for static models; preserve the outline's real color separately.
    vec4 outlineControl = vec4(1.0);
    #define Color outlineControl
    #define ENTITY
    #include <minecraft:objmc_main.glsl>
    #undef ENTITY
    #undef Color

    vertexColor = Color;
    gl_Position = ProjMat * ModelViewMat * vec4(Pos, 1.0);
}
