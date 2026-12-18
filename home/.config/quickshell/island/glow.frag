#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; vec4 tint; float core; float haze; };
void main() {
    float d = length(qt_TexCoord0 - .5) * 2.;
    float edge = 1. - smoothstep(.55, 1., d);
    fragColor = vec4(tint.rgb * (exp(-d * d * core) * 1.5 + exp(-d * haze) * .75) * edge, 0.) * qt_Opacity;      // alpha 0 = add
}
