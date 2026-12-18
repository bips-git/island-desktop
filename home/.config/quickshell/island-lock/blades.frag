#version 440
// Nine shutter blades around an opening whose edges are `gap` away from the middle.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; vec4 metal; vec4 edge; float aspect; float cy; float gap; float twist; float light; float dot_; };
const float A = 6.2831853 / 9.;
void main() {
    vec2 p = vec2((qt_TexCoord0.x - .5) * aspect, qt_TexCoord0.y - cy);
    float n = twist + A * .5, deep = -9., half_ = gap * tan(A * .5);
    float prev = dot(p, vec2(cos(n - A), sin(n - A))) - gap, own = 1., before = -1., at = 0., tb = 0.;
    for (int i = 0; i < 9; i++) {
        float g = n + float(i) * A;
        float d = dot(p, vec2(cos(g), sin(g))) - gap;
        deep = max(deep, d);
        if (d > 0. && prev <= 0.) { own = d; before = -prev; at = g; }    // the first edge this point lies outside of
        prev = d;
    }
    float cover = smoothstep(-dot_, dot_ * .2, deep);
    if (cover <= 0.) { fragColor = vec4(0.); return; }
    if (at == 0.) { at = atan(p.y, p.x); own = 0.; before = 1.; }
    float li = .5 + .5 * cos(at - light), lb = .5 + .5 * cos(at - A - light);
    vec3 col = metal.rgb * (.42 + li * .85) * mix(1.16, .74, smoothstep(0., .75, own)) * (1. - .42 * exp(-before * 22.));   // in the shadow of its neighbour
    float t = dot(p, vec2(-sin(at), cos(at))) + half_, tp = dot(p, vec2(-sin(at - A), cos(at - A))) + half_;
    float l1 = (1. - smoothstep(0., dot_ * 1.6, own)) * exp(-max(t, 0.) * 2.6) * (.55 + .45 * li);
    float l2 = (1. - smoothstep(0., dot_ * 1.1, before)) * exp(-max(tp, 0.) * 2.6) * (.55 + .45 * lb);
    col = mix(col, edge.rgb, clamp(max(l1, l2), 0., 1.));
    col += (fract(sin(dot(gl_FragCoord.xy, vec2(12.9898, 78.233))) * 43758.5453) - .5) / 200.;
    fragColor = vec4(col, 1.) * cover * qt_Opacity;
}
