#!/usr/bin/env python3
"""Builds the "Sweet" sound theme in ~/.local/share/sounds/sweet. Edit SOUNDS, run again, then:
systemctl --user restart sounds
A note is (start ms, pitch, decay ms, loudness). Everything is C major pentatonic, so overlaps stay pleasant."""
import math, os, struct, subprocess, wave
RATE = 48000
OUT = os.path.expanduser("~/.local/share/sounds/sweet")
SEMI = dict(C=0, D=2, E=4, G=7, A=9)
hz = lambda n: 440 * 2 ** ((SEMI[n[0]] + 12 * (int(n[1]) + 1) - 69) / 12)
# partial ratio, level, decay factor
MALLET = [(1, 1, 1), (2, .12, .6), (3.93, .22, .22)]
GLASS = [(1, 1, 1), (2.0, .28, .7), (3.01, .10, .4)]
DROP = [(1, 1, 1), (2, .06, .5)]

# name: (voice, level, notes)
SOUNDS = {
    "tap":          (MALLET, .28, [(0, "E6", 16, 1)]),
    "focus":        (DROP,   .14, [(0, "C6", 14, 1)]),
    "turn":         (MALLET, .30, [(0, "A5", 22, 1)]),
    "toggle":       (MALLET, .36, [(0, "G5", 24, .8), (45, "A5", 32, 1)]),
    "window-open":  (MALLET, .42, [(0, "G5", 35, .7), (55, "C6", 60, 1)]),
    "window-close": (MALLET, .36, [(0, "C6", 30, .8), (55, "G5", 50, .9)]),
    "window-move":  (MALLET, .34, [(0, "D5", 28, .8), (40, "G5", 32, .9)]),
    "max":          (MALLET, .36, [(0, "C5", 28, .7), (35, "G5", 32, .8), (70, "C6", 48, 1)]),
    "restore":      (MALLET, .34, [(0, "C6", 28, .8), (35, "G5", 32, .8), (70, "C5", 48, 1)]),
    "ws-next":      (DROP,   .38, [(0, "D5", 35, .7), (40, "A5", 50, 1)]),
    "ws-prev":      (DROP,   .38, [(0, "A5", 35, .8), (40, "D5", 50, 1)]),
    "layer-open":   (GLASS,  .28, [(0, "A5", 40, .8), (50, "E6", 60, .8)]),
    "layer-close":  (GLASS,  .26, [(0, "E6", 35, .7), (50, "A5", 55, .9)]),
    "panel-open":   (DROP,   .34, [(0, "E5", 24, .7), (35, "A5", 40, 1)]),
    "panel-close":  (DROP,   .28, [(0, "A5", 24, .7), (35, "E5", 38, 1)]),
    "copy":         (MALLET, .28, [(0, "C6", 14, .8), (50, "E6", 18, 1)]),
    "trash":        (DROP,   .42, [(0, "G5", 24, .8), (45, "D5", 30, .9), (90, "G4", 50, 1)]),
    "mic-on":       (GLASS,  .34, [(0, "C5", 35, .8), (60, "G5", 55, 1)]),
    "mic-off":      (GLASS,  .34, [(0, "G5", 35, .8), (60, "C5", 55, 1)]),
    "key-on":       (MALLET, .32, [(0, "D6", 20, 1)]),
    "key-off":      (MALLET, .32, [(0, "G5", 20, 1)]),
    "rec-stop":     (GLASS,  .38, [(0, "G5", 35, .8), (70, "G5", 35, .8), (140, "C5", 70, 1)]),
    "lock":         (GLASS,  .38, [(0, "E6", 40, .7), (60, "C6", 45, .8), (120, "G5", 85, 1)]),
    "unlock":       (GLASS,  .38, [(0, "G5", 40, .8), (60, "C6", 45, .8), (120, "E6", 85, .9)]),
    "bt-on":        (GLASS,  .36, [(0, "A5", 40, .8), (70, "D6", 70, 1)]),
    "bt-off":       (GLASS,  .34, [(0, "D6", 40, .8), (70, "A5", 70, 1)]),
    "battery-full": (GLASS,  .38, [(0, "G5", 45, .7), (70, "C6", 50, .8), (140, "G6", 85, .6)]),
    # freedesktop names: also used by Noctalia, kitty, GTK and Qt apps
    "audio-volume-change":  (MALLET, .40, [(0, "A5", 24, 1)]),
    "message-new-instant":  (GLASS,  .46, [(0, "E6", 55, .8), (90, "A6", 95, .7)]),
    "message":              (GLASS,  .44, [(0, "C6", 55, .8), (90, "E6", 90, .8)]),
    "dialog-information":   (GLASS,  .42, [(0, "A5", 50, .8), (80, "C6", 85, .9)]),
    "dialog-warning":       (GLASS,  .46, [(0, "A5", 50, 1), (110, "A5", 85, 1)]),
    "dialog-error":         (MALLET, .50, [(0, "E5", 45, 1), (90, "C5", 85, 1)]),
    "bell":                 (GLASS,  .38, [(0, "C6", 70, 1)]),
    "complete":             (GLASS,  .42, [(0, "C5", 40, .7), (60, "E5", 40, .7), (120, "G5", 45, .8), (180, "C6", 95, 1)]),
    "window-attention":     (GLASS,  .42, [(0, "D6", 40, .9), (90, "D6", 75, 1)]),
    "window-question":      (GLASS,  .42, [(0, "G5", 45, .8), (80, "D6", 85, 1)]),
    "camera-shutter":       (MALLET, .46, [(0, "G6", 10, .9), (55, "D6", 18, 1)]),
    "device-added":         (MALLET, .46, [(0, "C5", 38, .8), (75, "G5", 70, 1)]),
    "device-removed":       (MALLET, .44, [(0, "G5", 38, .8), (75, "C5", 70, 1)]),
    "power-plug":           (GLASS,  .42, [(0, "C5", 40, .7), (60, "G5", 45, .8), (120, "E6", 90, .9)]),
    "power-unplug":         (GLASS,  .38, [(0, "E6", 38, .7), (65, "G5", 80, 1)]),
    "network-connectivity-established": (GLASS, .36, [(0, "D5", 38, .7), (55, "G5", 40, .8), (110, "D6", 75, .9)]),
    "network-connectivity-lost":        (GLASS, .36, [(0, "D6", 38, .7), (55, "G5", 40, .8), (110, "D5", 75, 1)]),
    "service-login":        (GLASS,  .44, [(0, "C5", 70, .7), (95, "G5", 80, .7), (190, "C6", 90, .8), (285, "E6", 130, .9)]),
    "service-logout":       (GLASS,  .42, [(0, "E6", 60, .7), (80, "C6", 65, .8), (160, "G5", 110, .9)]),
    "trash-empty":          (DROP,   .42, [(0, "D6", 22, .7), (40, "A5", 24, .8), (80, "E5", 28, .9), (120, "C5", 55, 1)]),
    "battery-low":          (GLASS,  .48, [(0, "A5", 60, 1), (130, "E5", 110, 1)]),
    "battery-caution":      (GLASS,  .55, [(0, "A5", 50, 1), (110, "E5", 50, 1), (260, "A5", 50, 1), (370, "E5", 110, 1)]),
}
for i, n in enumerate(["C5", "D5", "E5", "G5", "A5", "C6", "D6", "E6"]):   # rises with brightness
    SOUNDS[f"bright-{i}"] = (DROP, .30, [(0, n, 24, 1)])
ALIAS = {"screen-capture": "camera-shutter", "dialog-question": "window-question", "bell-terminal": "bell",
         "bell-window-system": "bell", "suspend-error": "dialog-error", "dialog-error-serious": "dialog-error", "dialog-error-critical": "dialog-error", "complete-download": "complete",
         "desktop-login": "service-login", "desktop-logout": "service-logout"}

def render(voice, level, notes):
    total = max(t + d * 5.5 for t, _, d, _ in notes) / 1000
    buf = [0.0] * int(RATE * total)
    for t, note, d, amp in notes:
        f, s0 = hz(note), int(t * RATE / 1000)
        for ratio, lv, df in voice:
            w, tau = 2 * math.pi * f * ratio / RATE, d * df * RATE / 1000
            for i in range(min(len(buf) - s0, int(tau * 7))):
                buf[s0 + i] += amp * lv * math.exp(-i / tau) * math.sin(w * i)
    fi, fo = int(.0025 * RATE), int(.015 * RATE)
    for i in range(fi): buf[i] *= .5 - .5 * math.cos(math.pi * i / fi)
    for i in range(fo): buf[-1 - i] *= i / fo
    peak = max(map(abs, buf))
    return [x / peak * level for x in buf]

if __name__ == "__main__":
    for d in ("wav", "stereo"): os.makedirs(f"{OUT}/{d}", exist_ok=True)
    for name, spec in SOUNDS.items():
        pcm = render(*spec)
        with wave.open(f"{OUT}/wav/{name}.wav", "wb") as w:
            w.setnchannels(2); w.setsampwidth(2); w.setframerate(RATE)
            w.writeframes(b"".join(struct.pack("<hh", v, v) for v in (int(x * 32767) for x in pcm)))
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", f"{OUT}/wav/{name}.wav", "-c:a", "libvorbis", "-q:a", "6", f"{OUT}/stereo/{name}.oga"], check=True)
        print(f"{name:34}{len(pcm) * 1000 // RATE:5} ms")
    for a, b in ALIAS.items():
        p = f"{OUT}/stereo/{a}.oga"
        if os.path.lexists(p): os.remove(p)
        os.symlink(f"{b}.oga", p)
    open(f"{OUT}/index.theme", "w").write("[Sound Theme]\nName=Sweet\nComment=Short soft chimes\nInherits=freedesktop\nDirectories=stereo\n\n[stereo]\nOutputProfile=stereo\n")
