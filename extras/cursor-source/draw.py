#!/usr/bin/env python3
"""Eight cursor styles as SVG on a 64x64 grid. draw(style, state, frame) -> svg. Also used to build the chosen theme."""
import json, math, os
C = dict(bg="#1c2133", raised="#2e354d", accent="#f0ad7f", fg="#eceef3", ink="#271a11")
try: C.update({k: v for k, v in json.load(open(os.path.expanduser("~/.config/island/colors.json"))).items() if k in C})
except OSError: pass
HOT = dict(arrow=(8, 6), link=(27, 6), text=(32, 32), busy=(32, 32), move=(32, 32), resize=(32, 32))
STATES, FRAMES = list(HOT), 16
def hot(style, state):
    x, y = HOT[state]
    return (x - 3, y - 4) if style == "slab" and state == "link" else (x, y)

def mix(a, b, t):
    p = lambda h: [int(h[i:i + 2], 16) for i in (1, 3, 5)]
    return "#" + "".join(f"{round(x + (y - x) * t):02x}" for x, y in zip(p(a), p(b)))
def arc(a, b, r=17, c=32):
    p = lambda t: f"{c + r * math.cos(t):.2f} {c + r * math.sin(t):.2f}"
    return f"M{p(a)} A{r} {r} 0 {int(b - a > math.pi)} 1 {p(b)}"
def spiral(cx, cy, r, turns, spin=0, grow=1.0):
    n = 70; pts = []
    for i in range(n + 1):
        t = i / n; a = spin + t * turns * 2 * math.pi; q = r * t ** grow
        pts.append(f"{cx + q * math.cos(a):.2f} {cy + q * math.sin(a):.2f}")
    return "M" + " L".join(pts)

KITE = "M10 8 L48 27 L29.5 32.5 L21 50 Z"
DROP = "M9 7 C22 7 33 9 42 17 A18.5 18.5 0 1 1 17 42 C9 33 9 20 9 7 Z"
NEEDLE = "M10 8 L38 22 L24.5 26 L18.5 39 Z"
# a shape is a list of (path, line width, filled)
def shape(state, f=0, arrow=KITE):
    a = f / FRAMES * 2 * math.pi
    return dict(
        arrow=[(arrow, 4, 1)],
        link=[("M27 11 V40", 8.5, 0), ("M35.5 29 V42", 8.5, 0), ("M43.5 31 V42", 8.5, 0), ("M50.5 34.5 V43", 7.5, 0),
              ("M16 37 L27 48", 8.5, 0), ("M27 40 H50 V46 Q49 54 41 54 H35 Q30 54 27 48 Z", 6, 1)],
        text=[("M32 15 V49", 4.5, 0), ("M25 11 Q32 11 32 17 Q32 11 39 11", 4.5, 0), ("M25 53 Q32 53 32 47 Q32 53 39 53", 4.5, 0)],
        busy=[(arc(a, a + 4.3), 7.5, 0)],
        move=[("M32 14 V50 M14 32 H50", 5, 0), ("M32 8 L38 15 H26 Z M32 56 L38 49 H26 Z M8 32 L15 26 V38 Z M56 32 L49 26 V38 Z", 3, 1)],
        resize=[("M17 32 H47", 5, 0), ("M9 32 L19 23 V41 Z M55 32 L45 23 V41 Z", 3.5, 1)])[state]
def paint(sh, col, grow=0.0, dx=0, dy=0):
    out = "".join(f'<path d="{d}" fill="{col if fill else "none"}" stroke="{col}" stroke-width="{w + 2 * grow}"/>' for d, w, fill in sh)
    return f'<g stroke-linejoin="round" stroke-linecap="round"' + (f' transform="translate({dx} {dy})"' if dx or dy else "") + f">{out}</g>"
def mask(id, body): return f'<mask id="{id}" maskUnits="userSpaceOnUse" x="-8" y="-8" width="80" height="80">{body}</mask>'
def grad(id, a, b, x1=8, y1=6, x2=46, y2=52): return f'<linearGradient id="{id}" gradientUnits="userSpaceOnUse" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}"><stop stop-color="{a}"/><stop offset="1" stop-color="{b}"/></linearGradient>'
FOLDS = "M28 30 V41 M39.5 32 V41 M47.3 35 V42"
def folds(state, col): return f'<path d="M31.3 31 V41 M39.5 32 V41 M47.2 35 V42" stroke="{col}" stroke-width="1.5" stroke-linecap="round"/>' if state == "link" else ""

# --- the styles
def ember(s, f):
    sh = shape(s, f); hi, lo = mix(C["accent"], "#ffffff", .28), mix(C["accent"], "#c2492f", .45)
    return grad("g", hi, lo) + paint(sh, C["ink"], 2.4) + paint(sh, "url(#g)") + folds(s, C["ink"])
def slab(s, f):
    sh = shape(s, f); side, deep = C["accent"], mix(C["accent"], C["ink"], .5)
    o = "".join(paint(sh, C["ink"], 2, i, i) for i in range(0, 7, 2))
    o += "".join(paint(sh, mix(side, deep, i / 6), 0, i, i) for i in (6, 5, 4, 3, 2, 1))
    o += paint(sh, C["fg"]) + folds(s, deep)
    return o if s == "arrow" else f'<g transform="translate(-3 {-4 if s == "link" else -3}) ">{o}</g>'
def shard(s, f):
    sh = shape(s, f)
    facet = dict(arrow="M10 8 L29.5 32.5 L21 60 L0 60 L0 0 Z", link="M32 0 H70 V70 H32 Z", text="M32 0 H70 V70 H32 Z", busy="M0 64 L64 0 V64 Z",
                 move="M32 32 L64 0 V64 Z M32 32 L0 0 V64 Z", resize="M0 32 H64 V64 H0 Z")[s]
    fold = '<path d="M10 8 L29.5 32.5" stroke="#fff" stroke-opacity=".75" stroke-width="1.2"/>' if s == "arrow" else ""
    return mask("m", paint(sh, "#fff")) + grad("g", mix(C["accent"], "#ffffff", .62), C["accent"]) + grad("h", mix(C["accent"], "#b03a48", .45), mix(C["bg"], "#8a3350", .7)) \
        + paint(sh, C["bg"], 2.2) + paint(sh, "url(#g)") + f'<g mask="url(#m)"><path d="{facet}" fill="url(#h)"/>{fold}</g>' + folds(s, C["bg"])
def glass(s, f):
    sh = shape(s, f)
    return mask("i", paint(sh, "#fff")) + mask("r", paint(sh, "#fff", 1.4) + paint(sh, "#000", -.4)) + mask("e", paint(sh, "#fff", 2.8) + paint(sh, "#000", 1.2)) \
        + grad("g", "#ffffff", C["accent"]) + grad("b", "#ffffff", mix(C["accent"], "#ffffff", .25)) \
        + f'<rect width="64" height="64" fill="{C["bg"]}" fill-opacity=".9" mask="url(#e)"/><rect width="64" height="64" fill="{mix(C["raised"], "#8fa2d8", .45)}" fill-opacity=".62" mask="url(#i)"/>' \
        + '<rect width="64" height="64" fill="url(#g)" fill-opacity=".38" mask="url(#i)"/><rect width="64" height="64" fill="url(#b)" mask="url(#r)"/>' \
        + folds(s, "#ffffff")
def wire(s, f):
    sh = shape(s, f)
    tip = f'<circle cx="10" cy="8" r="4.2" fill="{C["accent"]}"/>' if s == "arrow" else ""
    if s == "link": tip = f'<circle cx="27" cy="11" r="3.2" fill="{C["accent"]}"/>'
    if s in ("move", "resize"): tip = f'<circle cx="32" cy="32" r="4.4" fill="{C["accent"]}"/>'
    if s == "text": return paint(sh, C["bg"], 1.6) + paint(sh, C["fg"], -.9) + f'<circle cx="32" cy="32" r="3.4" fill="{C["accent"]}"/>'
    if s == "busy":
        a = f / FRAMES * 2 * math.pi + 4.3
        tip = f'<circle cx="{32 + 17 * math.cos(a):.2f}" cy="{32 + 17 * math.sin(a):.2f}" r="5" fill="{C["accent"]}"/>'
        return paint(sh, C["bg"], .6) + paint(sh, C["fg"], -2.3) + tip
    return mask("r", paint(sh, "#fff", 1.1) + paint(sh, "#000", -1.4)) + paint(sh, C["bg"], 2.6) + f'<rect width="64" height="64" fill="{C["fg"]}" mask="url(#r)"/>' + folds(s, mix(C["fg"], C["bg"], .35)) + tip
def fossil(s, f):
    bone, warm = mix(C["fg"], C["accent"], .18), mix(C["accent"], C["ink"], .28)
    if s == "arrow":
        sh = [(DROP, 2, 1)]; ribs = "".join(f'<path d="M{31 + 8.5 * math.cos(a):.2f} {31 + 8.5 * math.sin(a):.2f} L{31 + 15.5 * math.cos(a + .28):.2f} {31 + 15.5 * math.sin(a + .28):.2f}" stroke="{warm}" stroke-width="1.7"/>' for a in [i * math.pi / 8 for i in range(-4, 13)])
        return grad("g", "#ffffff", mix(bone, C["accent"], .55)) + paint(sh, C["ink"], 2.4) + paint(sh, "url(#g)") + f'<g fill="none" stroke-linecap="round">{ribs}<path d="{spiral(31, 31, 10.5, 2.1, 1.2)}" stroke="{C["ink"]}" stroke-width="2.3"/></g>'
    if s == "busy":
        d = spiral(32, 32, 20, 2.4, f / FRAMES * 2 * math.pi, .9)
        return f'<g fill="none" stroke-linecap="round"><path d="{d}" stroke="{C["ink"]}" stroke-width="9"/><path d="{d}" stroke="{bone}" stroke-width="4.6"/></g><circle cx="32" cy="32" r="3.4" fill="{C["accent"]}"/>'
    sh = shape(s, f); x = ""
    if s == "link": x = f'<path d="{spiral(38, 46.5, 5.6, 1.8)}" fill="none" stroke="{C["ink"]}" stroke-width="1.8" stroke-linecap="round"/>'
    if s in ("move", "resize"): x = f'<circle cx="32" cy="32" r="9.6" fill="{C["ink"]}"/><circle cx="32" cy="32" r="7.6" fill="{bone}"/><path d="{spiral(32, 32, 5.6, 1.7)}" fill="none" stroke="{C["ink"]}" stroke-width="1.8" stroke-linecap="round"/>'
    return grad("g", "#ffffff", mix(bone, C["accent"], .55)) + paint(sh, C["ink"], 2.4) + paint(sh, "url(#g)") + x
def moon(s, f):
    def dot(x, y, r): return f'<circle cx="{x:.2f}" cy="{y:.2f}" r="{r + 2}" fill="{C["bg"]}"/><circle cx="{x:.2f}" cy="{y:.2f}" r="{r}" fill="{C["accent"]}"/>'
    if s in ("arrow", "link", "busy"):
        if s == "busy":
            a = f / FRAMES * 2 * math.pi; p = lambda t: (32 + 18 * math.cos(t), 32 + 18 * math.sin(t))
            return f'<circle cx="32" cy="32" r="9.5" fill="{C["bg"]}"/><circle cx="32" cy="32" r="7" fill="{C["fg"]}"/><circle cx="32" cy="32" r="18" fill="none" stroke="{C["bg"]}" stroke-width="4" stroke-opacity=".55"/><circle cx="32" cy="32" r="18" fill="none" stroke="{C["fg"]}" stroke-width="1.5" stroke-opacity=".7"/>' + dot(*p(a), 5)
        off = (17, -2) if s == "link" else (0, 0)
        sh = shape("arrow", 0, NEEDLE)
        extra = dot(38, 38, 5) if s == "arrow" else f'<circle cx="55" cy="36" r="0"/>'
        if s == "link": extra = f'<circle cx="52" cy="37" r="9" fill="none" stroke="{C["bg"]}" stroke-width="5"/><circle cx="52" cy="37" r="9" fill="none" stroke="{C["accent"]}" stroke-width="2.4"/>' + dot(52, 37, 3.6)
        return extra + paint(sh, C["bg"], 2.2, *off) + paint(sh, C["fg"], 0, *off)
    sh = shape(s, f)
    if s == "text": return paint([sh[0]], C["bg"], 1.6) + paint([sh[0]], C["fg"], -.7) + dot(41, 49, 3.8)
    return paint([sh[1]], C["bg"], 2.2) + paint([sh[1]], C["fg"]) + dot(32, 32, 5)
PIX = dict(
    arrow="#... ##.. #o#. #oo# #ooo# #oooo# #ooooo# #oooooo# #ooo#### #o#oo# ##.#oo# #..#oo# ....##".split(),
    link="...## ..#oo# ..#oo# ..#oo### ..#oo#o### ##.#oo#o#o# #o##ooooo#o# #oo#ooooooo# .#oooooooo# ..#ooooooo# ..#oooooo# ...#ooooo# ...#######".split(),
    text="###.### #oo#oo# ###o### ..#o# ..#o# ..#o# ..#o# ..#o# ..#o# ..#o# ###o### #oo#oo# ###.###".split(),
    move="......#...... .....#o#..... ....#ooo#.... ...#ooooo#... ..####o####.. .#o##.#.##o#. #ooo##+##ooo# .#o##.#.##o#. ..####o####.. ...#ooooo#... ....#ooo#.... .....#o#..... ......#......".replace("##.#.##", "#ooooo#").replace("o##+##o", "ooo+ooo").split(),
    resize="...##...##... ..#o#...#o#.. .#oo#####oo#. #ooooo+ooooo# .#oo#####oo#. ..#o#...#o#.. ...##...##...".split())
def pixel(s, f):
    u = 4; o = []
    def px(x, y, c): o.append(f'<rect x="{x:g}" y="{y:g}" width="{u}" height="{u}" fill="{c}"/>')
    if s == "busy":
        ring = [(-1, -4), (1, -4), (3, -3), (4, -1), (4, 1), (3, 3), (1, 4), (-1, 4), (-3, 3), (-4, 1), (-4, -1), (-3, -3)]
        ring = [(-1, -4), (2, -3), (4, 0), (2, 3), (-1, 4), (-4, 3), (-5, 0), (-4, -3)]
        for i, (x, y) in enumerate(ring):
            age = (f // 2 - i) % 8; c = C["accent"] if age < 2 else C["fg"] if age < 5 else mix(C["fg"], C["bg"], .6)
            X, Y = 32 + x * 4.5, 32 + y * 4.5 - 2
            o.append(f'<rect x="{X - 2}" y="{Y - 2}" width="12" height="12" fill="{C["bg"]}"/><rect x="{X}" y="{Y}" width="8" height="8" fill="{c}"/>')
        return "".join(o)
    g = PIX[s]; w = max(map(len, g)); ox, oy = dict(arrow=(8, 4), link=(12, 4)).get(s, (32 - w * 2, 32 - len(g) * 2))
    for y, row in enumerate(g):
        n = len(row.rstrip("."))
        for x, c in enumerate(row):
            if c != ".": px(ox + x * u, oy + y * u, dict([("#", C["bg"]), ("o", C["fg"]), ("+", C["accent"])])[c])
            if c == "o" and (x + 1 >= n - 1) and s in ("arrow", "link"): o.pop(); px(ox + x * u, oy + y * u, C["accent"])
    return "".join(o)

# --- bananas: a bent centre line with a width along it; u runs from the inside (-1) to the belly (1)
Y = dict(pale="#fff3a8", sun="#ffdc3d", gold="#f2ae1e", deep="#cf7a14", brown="#4a2c14", stem="#9aa63a", cream="#fff8e3", seed="#a8763a")
BEND = ((10, 8), (9, 30), (23, 49), (54, 48))
SMILE = ((11, 21), (15, 49), (49, 49), (53, 21))
def body(t): return 2.5 + (6.6 * math.sin(math.pi * min(1, max(0, (t - .1) / .98))) ** .75 if t > .1 else 0)
def at(b, t, u, w=body):
    k = [(1 - t) ** 3, 3 * t * (1 - t) ** 2, 3 * t * t * (1 - t), t ** 3]
    d = [3 * (1 - t) ** 2, 6 * t * (1 - t), 3 * t * t]
    x, y = (sum(k[i] * b[i][j] for i in range(4)) for j in (0, 1))
    dx, dy = (sum(d[i] * (b[i + 1][j] - b[i][j]) for i in range(3)) for j in (0, 1))
    n = math.hypot(dx, dy) or 1
    return x - dy / n * u * w(t), y + dx / n * u * w(t)
def strip(b, u0, u1, t0=0.0, t1=1.0, n=26, w=body):
    ts = [t0 + (t1 - t0) * i / n for i in range(n + 1)]
    return "M" + " L".join(f"{x:.2f} {y:.2f}" for x, y in [at(b, t, u0, w) for t in ts] + [at(b, t, u1, w) for t in reversed(ts)]) + " Z"
def fil(d, c, extra=""): return f'<path d="{d}" fill="{c}" {extra}/>'
def edge(d, c=None, w=5): return f'<path d="{d}" fill="{c or Y["brown"]}" stroke="{c or Y["brown"]}" stroke-width="{w}" stroke-linejoin="round"/>'
def slice_(x=32, y=32, r=9):
    seeds = "".join(f'<ellipse cx="0" cy="{-r * .36}" rx="{r * .12}" ry="{r * .24}" fill="{Y["seed"]}" transform="translate({x} {y}) rotate({a})"/>' for a in (0, 120, 240))
    return f'<circle cx="{x}" cy="{y}" r="{r + 2}" fill="{Y["brown"]}"/><circle cx="{x}" cy="{y}" r="{r}" fill="{Y["sun"]}"/><circle cx="{x}" cy="{y}" r="{r - 1.8}" fill="{Y["cream"]}"/>' + seeds
def ripe(b, t0=0.0):
    o = fil(strip(b, -1, 1, t0), Y["sun"]) + fil(strip(b, .3, 1, t0), Y["gold"]) + fil(strip(b, .78, 1, t0 + .05, .97), Y["deep"], 'opacity=".55"')
    o += fil(strip(b, -.72, -.38, max(.26, t0 + .04), .8, w=lambda t: body(t)), Y["pale"])
    for t, u in ((.5, .12), (.63, .5), (.72, -.1)):
        x, y = at(b, t, u); o += f'<circle cx="{x:.2f}" cy="{y:.2f}" r="1.1" fill="{Y["deep"]}"/>'
    if t0 == 0: o += fil(strip(b, -1, 1, 0, .15), Y["stem"]) + fil(strip(b, -1, 1, 0, .045), Y["brown"])
    return o + fil(strip(b, -1, 1, .955, 1), Y["brown"])
CUTS = (0, .15, .34, .54, .75, .94, 1)
def facets(b, t0=0):
    cols = [(mix(Y["pale"], "#ffffff", .35), Y["pale"], Y["sun"]), (Y["sun"], Y["gold"], "#f7c22c"), ("#d9702a", "#a83e3a", "#7c2f48")]
    o = ""
    for i, (p, q) in enumerate(zip(CUTS, CUTS[1:])):
        if p < t0 - .01: continue
        for row, (u0, u1) in enumerate(((-1, -.25), (-.25, .4), (.4, 1))):
            c = cols[row][i % 3 if row else (i + 1) % 3]
            if i == 0: c = ("#c9cf62", "#8f9c3c", "#59702f")[row]
            if i == len(CUTS) - 2: c = ("#7a4a2a", Y["brown"], "#33202a")[row]
            o += fil(strip(b, u0, u1, p, q, 1), c, f'stroke="{c}" stroke-width=".4"')
    return o
def rough(b, t0=0):
    ts = [t for t in CUTS if t >= t0 - .01]
    return "M" + " L".join(f"{x:.2f} {y:.2f}" for x, y in [at(b, t, -1) for t in ts] + [at(b, t, 1) for t in reversed(ts)]) + " Z"
FLAPS = (((21, 35), (30, 18), (46, 15), (50, 30)), ((17, 37), (8, 31), (3, 41), (7, 53)))
flap = lambda t: .6 + 5.2 * (1 - t) ** .8
fruit = lambda t: 6.3 * min(1, (t / .16 + .001)) ** .5 if t < .16 else 6.3
def peeled(poly):
    dark = C["bg"] if poly else Y["brown"]; n = 3 if poly else 20; m = 4 if poly else 24
    f = strip(BEND, -1, 1, 0, .6, 8 if poly else 40, fruit)
    base = rough(BEND, .54) if poly else strip(BEND, -1, 1, .5)
    back, front = (strip(x, -1, 1, 0, 1, m, flap) for x in FLAPS)
    o = edge(back, dark) + edge(front, dark) + edge(f, dark) + edge(base, dark)
    o += fil(f, Y["cream"]) + fil(strip(BEND, .25, 1, .075 if poly else 0, .6, 7 if poly else 40, fruit), "#f3dfae")
    o += facets(BEND, .54) if poly else ripe(BEND, .5)
    x, y = at(BEND, .5, .1); o += f'<circle cx="{x:.2f}" cy="{y:.2f}" r="6.6" fill="{Y["gold"] if poly else Y["sun"]}"/>'   # hides the seam under the peel
    for x, a, b in ((FLAPS[0], Y["sun"], Y["cream"]), (FLAPS[1], "#e08a2a" if poly else Y["gold"], Y["sun"])):
        o += fil(strip(x, -1, 1, 0, 1, m, flap), a) + fil(strip(x, .15, 1, 0, 1, m, flap), b)
    return o
def banana(s, f, poly=False):
    dark = C["bg"] if poly else Y["brown"]; line = rough if poly else (lambda b: strip(b, -1, 1)); fill = facets if poly else ripe
    if s == "arrow": return edge(line(BEND), dark) + fill(BEND)
    if s == "link": return peeled(poly)
    if s == "busy": return f'<g transform="rotate({f * 360 / FRAMES:g} 32 32) translate(0 -4)">{edge(line(SMILE), dark)}{fill(SMILE)}</g>'
    sh = shape(s, f)
    if poly: 
        cut = dict(text="M32 0 H70 V70 H32 Z", move="M32 32 L64 0 V64 Z M32 32 L0 0 V64 Z", resize="M0 32 H64 V64 H0 Z")[s]
        o = mask("m", paint(sh, "#fff")) + grad("g", Y["pale"], Y["sun"]) + grad("h", "#e8912a", "#a83e3a") + paint(sh, dark, 2.2) + paint(sh, "url(#g)") + f'<path d="{cut}" fill="url(#h)" mask="url(#m)"/>'
    else: o = grad("g", Y["pale"], Y["gold"]) + paint(sh, dark, 2.2) + paint(sh, "url(#g)")
    return o if s == "text" else o + slice_(r=8)
def banana_shard(s, f): return banana(s, f, True)

STYLES = [
    ("banana", "Banana", "Ripe, with a few spots. It peels itself over links and spins when busy", banana),
    ("bananashard", "Banana Shard", "The same banana, folded from flat faces like Shard", banana_shard),
    ("shard", "Shard", "The paper dart from the first page", shard)]
EARLIER = [
    ("shard", "Shard", "A folded paper dart: a bright face and a shaded face", shard),
    ("slab", "Slab", "A thick tile with copper sides, like your power menu", slab),
    ("fossil", "Fossil", "A spiral shell, to go with your desert fossil wallpaper", fossil),
    ("glass", "Glass", "See-through body, bright rim", glass),
    ("moon", "Moon", "A small arrow with a satellite that reacts to what you point at", moon),
    ("wire", "Wire", "One thin line and a copper tip", wire),
    ("ember", "Ember", "Solid copper, soft corners", ember),
    ("pixel", "Pixel", "Blocky, from an old game console", pixel)]
BY = {s[0]: s[3] for s in EARLIER + STYLES}
def draw(style, state, frame=0, size=64):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 64 64"' + (' shape-rendering="crispEdges"' if style == "pixel" else "") + f' fill="none">{BY[style](state, frame)}</svg>'
