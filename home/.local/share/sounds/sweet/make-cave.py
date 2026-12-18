#!/usr/bin/env python3
"""Sounds of the cave lock screen: stone, fire, gems, the guardian and the jinn. Writes wav/cave-*.wav next to this file."""
import math, os, random, struct, wave
R = 44100; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "wav"); random.seed(5)
sin, exp, pi = math.sin, math.exp, math.pi
def blank(s): return [0.0] * int(R * s)
def noise(s): return [random.uniform(-1, 1) for _ in range(int(R * s))]
def svf(x, f, q=.7, kind="low"):           # filter; f is a number or a function of time
    lo = bd = 0.0; out = []; fixed = None if callable(f) else 2 * sin(pi * min(f, 7000) / R)
    for i, v in enumerate(x):
        k = fixed if fixed is not None else 2 * sin(pi * min(f(i / R), 7000) / R)
        lo += k * bd; hi = v - lo - bd / q; bd += k * hi; out.append(lo if kind == "low" else bd if kind == "band" else hi)
    return out
def env(x, fn): return [v * fn(i / R) for i, v in enumerate(x)]
def ramp(t, a, b): return 0 if t <= a else 1 if t >= b else .5 - .5 * math.cos(pi * (t - a) / (b - a))
def mix(*parts):                            # (signal, level, start in seconds)
    out = [0.0] * max(int(s * R) + len(x) for x, _, s in parts)
    for x, l, s in parts:
        o = int(s * R)
        for i, v in enumerate(x): out[o + i] += v * l
    return out
def hall(x, wet=.35, tail=.9):              # the cave answers
    n = len(x) + int(tail * R); dry = x + [0.0] * (n - len(x)); sum_ = [0.0] * n
    for ms, fb in ((43, .72), (59, .69), (71, .66), (97, .60)):
        d = int(ms * R / 1000); buf = [0.0] * d; lp = 0.0
        for i in range(n): y = buf[i % d]; lp += .35 * (y - lp); buf[i % d] = dry[i] + lp * fb; sum_[i] += y
    return [a + b * wet * .5 for a, b in zip(dry, sum_)]
def norm(x): p = max(map(abs, x)) or 1; return [v / p for v in x]
def save(name, x, level):
    x = norm(x); f = int(.004 * R); g = int(.03 * R)
    for i in range(f): x[i] *= i / f
    for i in range(g): x[-1 - i] *= i / g
    write(name, x, level)
def write(name, x, level):
    with wave.open(f"{OUT}/cave-{name}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes(b"".join(struct.pack("<h", int(v * level * 32767)) for v in x))
    print(f"{name:10}{len(x) * 1000 // R:6} ms")

def grind(s):                               # stone on stone: rough, uneven, with small cracks
    low = svf(noise(s), 210, 1.4); mid = svf(noise(s), 900, 1.2, "band"); wob = norm(svf(noise(s), 14, .7))
    x = [(1.5 * a + .35 * b) * (.55 + .8 * abs(c)) for a, b, c in zip(low, mid, wob)]
    for _ in range(int(s * 16)):
        i = random.randrange(len(x) - 900); a = random.uniform(.2, .7)
        for j in range(800): x[i + j] += a * random.uniform(-1, 1) * exp(-j / 110)
    return norm(x)
def boom(f=62, s=.7):
    x = blank(s); ph = 0
    for i in range(len(x)): t = i / R; ph += 2 * pi * (f * .62 + f * .9 * exp(-t * 22)) / R; x[i] = sin(ph) * exp(-t * 7)
    return norm(mix((x, 1, 0), (svf(env(noise(.16), lambda t: exp(-t * 38)), 480), 1.5, 0)))
def bell(f, s=.5, d=.13, parts=((1, 1, 1), (2.76, .35, .5), (5.4, .16, .25))):
    x = blank(s)
    for r, l, k in parts:
        if f * r > 15000: continue
        for i in range(len(x)): t = i / R; x[i] += l * sin(2 * pi * f * r * t) * exp(-t / (d * k)) * min(1, (s - t) * 12)
    return x
def wind(s, a, b): return norm(env(svf(noise(s), lambda t: a + (b - a) * sin(pi * t / s) ** 2, 1.6, "band"), lambda t: sin(pi * t / s) ** 1.5))
N = lambda n: 523.25 * 2 ** (n / 12)

save("close", hall(mix((wind(.75, 300, 900), .30, 0), (env(grind(.55), lambda t: ramp(t, 0, .2)), .55, .42), (boom(64), 1, .80), (boom(80, .4), .4, 1.06)), .4), .62)
save("shut", hall(mix((env(grind(.34), lambda t: ramp(t, 0, .1)), .6, 0), (boom(64), 1, .32), (boom(80, .4), .4, .62)), .4), .58)
save("open", hall(mix((boom(90, .4), .5, 0), (env(grind(.85), lambda t: ramp(t, 0, .1) * (1 - ramp(t, .6, .85))), .8, .02), *[(bell(N(n), .6, .16), .13, .42 + i * .07) for i, n in enumerate((0, 4, 7, 12, 16))]), .4), .55)
save("fly", hall(mix((wind(1.0, 350, 2600), 1, 0)), .25, .5), .30)
for i, n in enumerate((12, 14, 16, 19, 21, 24, 26)):     # by position, like the colours of the gems
    save(f"gem-{i}", mix((bell(N(n), .34, .075), 1, .0), (svf(env(noise(.02), lambda t: exp(-t * 400)), 4200, 2, "band"), .8, 0), (bell(N(n) * 1.004, .2, .03), .35, .085)), .26)
save("gem-out", mix((bell(N(7), .12, .022), 1, 0), (bell(N(2), .12, .022), .8, .035)), .16)
def growl():                                # three grunts, one for each shake of the head: "nuh-uh-uh"
    s = 2.0; x = blank(s); ph = 0; jit = norm(svf(noise(s), 30, .7))
    for i in range(len(x)):
        t = i / R; f = 58 + 12 * sin(2 * pi * t * 1.3) * exp(-t) - 7 * t + 5 * jit[i]; ph = (ph + f / R) % 1; x[i] = (2 * ph - 1) + .5 * (1 if (ph * .5) % 1 > .25 else -1) * .4
    x = [v * (1 + .7 * n) for v, n in zip(x, norm(svf(noise(s), 500, .8)))]
    mouth = lambda a, b: (lambda t: a + b * max(0, sin(2 * pi * t / .383 - .6)))
    v = mix((svf(x, mouth(310, 330), 5, "band"), 1, 0), (svf(x, mouth(800, 420), 6, "band"), .55, 0), (svf(x, 150), .9, 0))
    shape = lambda t: sum(a * ramp(t, c, c + .07) * (1 - ramp(t, c + .16, c + .36)) for c, a in ((.0, .8), (.40, 1), (.80, .85))) + .25 * ramp(t, 1.1, 1.3) * (1 - ramp(t, 1.4, 1.95))
    return env(norm(v), shape)
save("no", hall(mix((boom(55, .6), .5, 0), (env(grind(.4), lambda t: 1 - ramp(t, .1, .4)), .22, 0), (growl(), 1, .28)), .35), .62)
def jinn():
    run = [(bell(N(n + 12), .7, .16), .22, i * .052) for i, n in enumerate((-12, -8, -5, 0, 4, 7, 12, 16, 19, 24))]
    chord = [(env(bell(N(n), 2.0, .75, ((1, 1, 1), (2, .25, .6), (3, .08, .4))), lambda t: ramp(t, 0, .09)), .42, .50) for n in (-12, 0, 4, 7, 12)]
    dust = [(bell(N(random.choice((24, 26, 28, 31, 33))), .3, .05), random.uniform(.03, .09), random.uniform(.5, 1.7)) for _ in range(18)]
    return mix(*run, *chord, *dust, (wind(.7, 600, 3800), .16, 0))
save("yes", hall(jinn(), .4, 1.0), .50)
save("flare", mix((wind(.5, 200, 1300), 1, 0), (boom(90, .3), .35, .05)), .26)
def fire(s=4.0):                            # seamless loop
    extra = .5; x = norm(env(svf(noise(s + extra), 240, .8), lambda t: 1)); w = norm(svf(noise(s + extra), 6, .7)); x = [v * (.6 + .4 * k) * .5 for v, k in zip(x, w)]
    for _ in range(46):
        i = random.randrange(int(R * extra), int(R * s) - 2000); a = random.uniform(.12, 1) ** 2; d = random.uniform(12, 90)
        for j in range(900): x[i + j] += a * random.uniform(-1, 1) * exp(-j / d)
    n, m = int(s * R), int(extra * R); p = max(map(abs, x)); x = [v / p for v in x]
    return [x[i] if i >= m else x[i] * (i / m) ** .5 + x[n + i] * (1 - i / m) ** .5 for i in range(n)]
write("fire", fire(), .20)
