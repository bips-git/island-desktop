#version 440
// The light around the planet. Drawn once into a picture; after that only its strength changes.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; vec4 tint; float aspect; float rim; float cy; };
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void main() {
    vec2 c = vec2((qt_TexCoord0.x - .5) * aspect, qt_TexCoord0.y - cy), w = normalize(c + 1e-5);
    float r = length(c), fall = max(r - rim, 0.);
    float st = noise(w * 1.7 + 9.37) * .75 + noise(w * 5. + 31.43) * .28 + noise(w * 13. + 70.29) * .07 + .22 * abs(dot(w, vec2(.878, -.479)));
    float cor = (exp(-fall * (11. - st * 8.5)) * (.35 + st * .8) + exp(-fall * 80.) * .4 + smoothstep(.004, 0., abs(r - rim)) * .5) * .95;
    vec3 col = tint.rgb * cor;
    col += (hash(gl_FragCoord.xy) - .5) / 170.;                          // hides steps in the dark
    fragColor = vec4(max(col, 0.), 0.) * qt_Opacity;
}
