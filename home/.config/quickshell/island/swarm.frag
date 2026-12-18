#version 440
// Two pictures (the form before and the form now) seen through a swarm of specks.
// Each speck samples its picture at its own cell and is blown about while `part` runs 0 to 1 or while `stir` is above 0.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix; float qt_Opacity;
    vec2 size; vec2 sizeA; vec2 sizeB; vec2 mouse;
    float part; float stir; float pitch; float seed;
};
layout(binding = 1) uniform sampler2D before;
layout(binding = 2) uniform sampler2D after;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
vec4 specks(sampler2D pic, vec2 full, vec2 at, float loose, float thin) {
    vec4 sum = vec4(0.);
    vec2 home = floor(at / pitch);
    int reach = loose > .001 ? 1 : 0;
    for (int y = -reach; y <= reach; y++) for (int x = -reach; x <= reach; x++) {
        vec2 cell = home + vec2(x, y);
        float h = hash(cell + seed), h2 = hash(cell.yx + seed + 7.);
        if (h2 < thin) continue;
        vec2 middle = (cell + .5) * pitch, uv = middle / full;
        if (uv.x < 0. || uv.y < 0. || uv.x > 1. || uv.y > 1.) continue;
        vec2 q = vec2(pitch * .25) / full;                                       // what the whole cell covers, not one point of it
        vec4 c = .25 * (textureLod(pic, uv + q, 0.) + textureLod(pic, uv - q, 0.) + textureLod(pic, uv + vec2(q.x, -q.y), 0.) + textureLod(pic, uv + vec2(-q.x, q.y), 0.));
        vec2 d = abs(at - middle - (vec2(h, h2) - .5) * pitch * 1.8 * loose);
        float r = pitch * .5 * mix(.5, .8, smoothstep(.1, .9, c.a));          // fuller cells get bigger specks
        sum = max(sum, c * (1. - smoothstep(r - .28, r + .28, max(d.x, d.y))) * smoothstep(.08, .45, c.a));
    }
    return sum;
}
void main() {
    vec2 p = qt_TexCoord0 * size;
    vec2 n = vec2(noise(p * vec2(.013, .05) + seed) + noise(p * vec2(.05, .09) - seed) - 1., noise(p * vec2(.02, .06) + seed + 40.) + noise(p * vec2(.07, .07) + 9.) - 1.);
    vec2 away = p - mouse; float near = exp(-dot(away, away) / 500.);
    vec2 push = away * near * .8;
    float a = part, b = 1. - part, s = stir;
    vec4 c = vec4(0.);
    if (b > .002) c = specks(before, sizeA, p - push - n * vec2(150., 34.) * a * a, min(1., a * 3. + near * 2.), a * a * 1.02);
    if (a > .002) c = max(c, specks(after, sizeB, p - push + n * vec2(150., 34.) * (b * b + s * .25), min(1., (b + s) * 3. + near * 2.), b * b * 1.02));
    fragColor = c * qt_Opacity;
}
