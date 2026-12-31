#version 330
#extension GL_ARB_separate_shader_objects : require

#include <minecraft:dynamictransforms.glsl>
uniform sampler2D Sampler0;
layout(location = 0) in vec4 vertexColor;
layout(location = 1) in vec2 texCoord;
layout(location = 2) in vec2 texCoord2;
layout(location = 3) in float transition;
layout(location = 4) in float ocCarrierFailure;
layout(location = 5) flat in int isCustom;
layout(location = 0) out vec4 fragColor;

void main() {
    // Match objcubed's handling of partially recovered carrier quads.
    float failureX = dFdx(ocCarrierFailure);
    float failureY = dFdy(ocCarrierFailure);
    if (ocCarrierFailure != 0.0 || failureX != 0.0 || failureY != 0.0 || isCustom == 4) discard;
    vec4 color = transition > 0.0
        ? mix(texture(Sampler0, texCoord), texture(Sampler0, texCoord2), transition)
        : texture(Sampler0, texCoord);
    if (color.a == 0.0) discard;
    fragColor = vec4(ColorModulator.rgb * vertexColor.rgb, ColorModulator.a);
}
