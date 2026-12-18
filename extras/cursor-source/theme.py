#!/usr/bin/env python3
"""Build the Banana XCursor theme: theme.py OUTDIR [sheet.png]. Names and aliases follow Bibata."""
import io, os, struct, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
from draw import *
SIZES = (24, 32, 36, 48, 64, 72, 96)          # nominal; the canvas is 4/3 of it. 36 = 24 on the 1.5x screen
REF = os.path.expanduser("~/.local/share/icons/Bibata-Modern-Ice/cursors")
B = Y["brown"]; RED, GREEN = "#e5484d", "#5f9e2f"
PRE = grad("k", Y["pale"], Y["gold"])
def lines(d, w, c="url(#k)", o=2.2): return paint([(d, w, 0)], B, o) + paint([(d, w, 0)], c)
def rot(a, body): return f'<g transform="rotate({a} 32 32)">{body}</g>'
def badge(c, mark): return f'<circle cx="46" cy="17" r="12.5" fill="{B}"/><circle cx="46" cy="17" r="10.3" fill="{c}"/><path d="{mark}" stroke="#fff" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round"/>'
arrow = banana("arrow", 0); ew = banana("resize", 0)
def smile(extra=""): return f'<g transform="translate(0 -4)">{edge(strip(SMILE, -1, 1))}{ripe(SMILE)}{extra}</g>'
def bunch():
    o = ""
    for a in (66, 34, 2): o += f'<g transform="rotate({a} 32 12) translate(22.5 3)">{edge(strip(BEND, -1, 1), w=5.5)}{ripe(BEND)}</g>'
    return f'<g transform="translate(10 5) scale(.68)">{o}<circle cx="32" cy="11" r="8" fill="{B}"/><circle cx="32" cy="11" r="4.8" fill="{Y["stem"]}"/></g>'
def bitten():
    # two round bites taken from the inside of the bend
    bite = [(27, 29, 6.5), (36, 29, 6.5)]
    m = mask("b", '<rect x="-8" y="-8" width="80" height="80" fill="#fff"/>' + "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#000"/>' for x, y, r in bite))
    rim = "".join(f'<circle cx="{x}" cy="{y}" r="{r + 1.3}" fill="none" stroke="{Y["cream"]}" stroke-width="3"/>' for x, y, r in bite)
    clip = mask("c", fil(strip(SMILE, -1, 1), "#fff"))
    return f'{m}{clip}<g transform="translate(0 -4)"><g mask="url(#b)">{edge(strip(SMILE, -1, 1))}{ripe(SMILE)}<g mask="url(#c)">{rim}</g></g></g>'
def lens(mark): return lines("M41 41 L53 53", 7) + f'<circle cx="27" cy="27" r="20" fill="{B}"/><circle cx="27" cy="27" r="17.8" fill="{Y["sun"]}"/><circle cx="27" cy="27" r="13.5" fill="{Y["cream"]}"/><path d="{mark}" stroke="{B}" stroke-width="4" stroke-linecap="round"/>'
def no(): return smile() + f'<circle cx="32" cy="32" r="22" stroke="{B}" stroke-width="10"/><path d="M17 17 L47 47" stroke="{B}" stroke-width="10"/><circle cx="32" cy="32" r="22" stroke="{RED}" stroke-width="5.6"/><path d="M17 17 L47 47" stroke="{RED}" stroke-width="5.6"/>'
single = paint([("M14 32 H42", 6, 0), ("M55 32 L40 21 V43 Z", 4, 1)], B, 2.2) + paint([("M14 32 H42", 6, 0), ("M55 32 L40 21 V43 Z", 4, 1)], "url(#k)")
hair = lines("M32 9 V25 M32 39 V55 M9 32 H25 M39 32 H55", 3.2) + f'<circle cx="32" cy="32" r="2.6" fill="{Y["sun"]}" stroke="{B}" stroke-width="1.6"/>'
mid, tip = (32, 32), HOT["arrow"]
R = {}
def put(names, hot, *frames): R.update({n: (hot, [PRE + f for f in frames]) for n in names.split()})
put("left_ptr wayland-cursor center_ptr pointer-move pencil", tip, arrow)
put("right_ptr", (56, 6), f'<g transform="translate(64 0) scale(-1 1)">{arrow}</g>')
put("hand2", tip, banana("link", 0))
put("hand1", mid, bunch()); put("grabbing", mid, bitten())
put("xterm", mid, banana("text", 0)); put("vertical-text", mid, rot(90, banana("text", 0)))
put("wait", mid, *[banana("busy", f) for f in range(FRAMES)])
put("left_ptr_watch", tip, *[arrow + f'<g transform="rotate({f * 120 / FRAMES:g} 46 17)">{slice_(46, 17, 10)}</g>' for f in range(FRAMES)])
put("move", mid, banana("move", 0))
put("sb_h_double_arrow left_side right_side left_tee right_tee", mid, ew)
put("sb_v_double_arrow top_side bottom_side top_tee bottom_tee", mid, rot(90, ew))
put("bd_double_arrow top_left_corner bottom_right_corner ul_angle lr_angle", mid, rot(45, ew))
put("fd_double_arrow top_right_corner bottom_left_corner ur_angle ll_angle", mid, rot(-45, ew))
put("sb_right_arrow", (56, 32), single); put("sb_left_arrow", (8, 32), rot(180, single))
put("sb_up_arrow", (32, 8), rot(-90, single)); put("sb_down_arrow", (32, 56), rot(90, single))
put("cross crosshair tcross dotbox", mid, hair)
put("plus", mid, lines("M32 14 V50 M14 32 H50", 7)); put("X_cursor", mid, lines("M17 17 L47 47 M47 17 L17 47", 7))
put("circle crossed_circle", mid, no())
put("dnd_no_drop", tip, arrow + badge(RED, "M41.5 12.5 L50.5 21.5 M50.5 12.5 L41.5 21.5"))
put("copy dnd-copy", tip, arrow + badge(GREEN, "M46 11.5 V22.5 M40.5 17 H51.5"))
put("link dnd-link", tip, arrow + badge("#3f7fd0", "M42 21 L50 13 M44 13 H50 V19"))
put("question_arrow dnd-ask", tip, arrow + badge("#3f7fd0", "M42.8 14 Q42.8 10.6 46 10.6 Q49.3 10.6 49.3 13.6 Q49.3 16 46 17.4 M46 22.6 V22.7"))
put("context-menu", tip, arrow + badge("#8a5a2c", "M41.5 12.5 H50.5 M41.5 17 H50.5 M41.5 21.5 H50.5"))
put("zoom-in", (27, 27), lens("M27 20 V34 M20 27 H34")); put("zoom-out", (27, 27), lens("M20 27 H34"))

def svg(body): return f'<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64" fill="none">{body}</svg>'.encode()
def render(body, px):
    out = subprocess.run(["rsvg-convert", "-w", str(px), "-h", str(px)], input=svg(body), capture_output=True, check=True).stdout
    return Image.open(io.BytesIO(out)).convert("RGBA")
def bgra(im):
    d = bytearray(im.convert("RGBa").tobytes()); d[0::4], d[2::4] = d[2::4], d[0::4]; return bytes(d)
def write(path, hot, frames):
    chunks = []
    for n in SIZES:
        px = n * 4 // 3
        for f in frames:
            xy = [min(px - 1, round(h * px / 64)) for h in hot]
            chunks.append((n, struct.pack("<9I", 36, 0xFFFD0002, n, 1, px, px, *xy, 55 if len(frames) > 1 else 0) + bgra(render(f, px))))
    pos = 16 + 12 * len(chunks); toc = b""
    for n, c in chunks: toc += struct.pack("<3I", 0xFFFD0002, n, pos); pos += len(c)
    open(path, "wb").write(struct.pack("<4s3I", b"Xcur", 16, 0x10000, len(chunks)) + toc + b"".join(c for _, c in chunks))

if __name__ == "__main__":
    want = {e.name for e in os.scandir(REF) if not e.is_symlink()}
    assert want == set(R), (want - set(R), set(R) - want)
    if len(sys.argv) > 2:
        names = sorted(R); sh = Image.new("RGB", (9 * 150, 6 * 130), "#1c2133"); sh.paste("#f2efe9", (675, 0, 1350, 780))
        from PIL import ImageDraw
        for i, n in enumerate(names):
            x, y = i % 9 * 150, i // 9 * 130; im = render(R[n][1][min(3, len(R[n][1]) - 1)], 96); sh.paste(im, (x + 10, y + 6), im)
            im = render(R[n][1][0], 32); sh.paste(im, (x + 112, y + 66), im); ImageDraw.Draw(sh).text((x + 10, y + 108), n, fill="#888")
        sh.save(sys.argv[2])
    out = sys.argv[1]; os.makedirs(out + "/cursors", exist_ok=True)
    open(out + "/index.theme", "w").write("[Icon Theme]\nName=Banana\nComment=Ripe banana cursors\nInherits=Bibata-Modern-Ice\n")
    with ThreadPoolExecutor(8) as ex: list(ex.map(lambda n: write(f"{out}/cursors/{n}", *R[n]), R))
    for e in os.scandir(REF):
        if e.is_symlink():
            p = f"{out}/cursors/{e.name}"
            if os.path.lexists(p): os.remove(p)
            os.symlink(os.readlink(e.path), p)
