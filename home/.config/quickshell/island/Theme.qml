pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Colours come from the wallpaper: its strongest colour becomes the accent, its darker tones the background.
// Lightness is fixed, so text stays readable with any picture.
Singleton {
    id: t
    readonly property string home: Quickshell.env("HOME")
    readonly property string conf: Quickshell.env("ISLAND_CONF") || home + "/.config/island"
    readonly property string pictures: home + "/Pictures/Wallpapers"
    readonly property alias saved: store          // settings that survive a restart
    readonly property string wallpaper: store.wallpaper || pictures + "/night-road.png"

    FileView {
        path: t.conf + "/settings.json"
        blockLoading: true; printErrors: false
        onAdapterUpdated: writeAdapter()
        JsonAdapter { id: store; property string wallpaper: ""; property bool silent: false; property bool sounds: true; property real loudness: .5; property var uses: ({}); property string bar: "dial"; property string place: "" }
    }
    ColorQuantizer { id: quant; source: "file://" + t.wallpaper; depth: 5; rescaleSize: 96 }

    readonly property var picked: {
        // base = the darker tone that fills most of the picture; accent = the strongest colour that stands apart from it
        const list = quant.colors.map(c => ({ h: Math.max(0, c.hslHue), s: c.hslSaturation, l: c.hslLightness, c: c.hslSaturation * (1 - Math.abs(2 * c.hslLightness - 1)) }))
        const strong = list.filter(c => c.c > .06)
        if (!strong.length) return {}
        const apart = (x, y) => { const d = Math.abs(x.h - y.h); return Math.min(d, 1 - d) }
        let x = 0, y = 0
        for (const c of strong) if (c.l < .5) { x += c.c * Math.cos(c.h * 6.2832); y += c.c * Math.sin(c.h * 6.2832) }
        const h = (Math.atan2(y, x) / 6.2832 + 1) % 1
        const base = { h, s: strong.reduce((m, c) => apart(c, { h }) < .1 ? Math.max(m, c.s) : m, .2) }
        const acc = strong.reduce((m, c) => c.c * (.5 + 1.6 * apart(c, base)) > m.c * (.5 + 1.6 * apart(m, base)) ? c : m)
        return { acc, base }
    }
    readonly property real accH: picked.acc?.h ?? .44
    readonly property real accS: Math.max(.6, Math.min(.8, picked.acc?.s ?? .46))
    readonly property real baseH: picked.base?.h ?? .57
    readonly property real baseS: Math.min(.3, picked.base?.s ?? .28)
    property color bg: Qt.hsla(baseH, baseS, .155, 1)
    property color raised: Qt.hsla(baseH, baseS * .85, .24, 1)
    property color accent: Qt.hsla(accH, accS, .72, 1)
    readonly property color dim: Qt.hsla(baseH, .16, .72, 1)
    readonly property color faint: Qt.hsla(baseH, .16, .38, 1)
    readonly property color fg: Qt.hsla(baseH, .22, .94, 1)
    readonly property color ink: Qt.hsla(accH, .4, .11, 1)
    readonly property color warn: "#f0a58f"
    Behavior on bg { ColorAnimation { duration: 400 } }
    Behavior on raised { ColorAnimation { duration: 400 } }
    Behavior on accent { ColorAnimation { duration: 400 } }

    readonly property string font: "Fantasque Sans Mono"
    readonly property var spring: [0.38, 1.21, 0.22, 1.0, 1, 1]     // a little past the target, then back
    readonly property var settle: [0.2, 0.8, 0.2, 1.0, 1, 1]

    // the lock screen and Hyprland's window border follow
    Timer { id: tell; interval: 700; running: true
        onTriggered: {
            if (!quant.colors.length) return
            out.setText(JSON.stringify({ wallpaper: t.wallpaper, bg: "" + t.bg, raised: "" + t.raised, accent: "" + t.accent, dim: "" + t.dim, fg: "" + t.fg, ink: "" + t.ink }))
            paintSoon.restart()
            Quickshell.execDetached(["hyprctl", "eval", `hl.config({ general = { col = { active_border = "rgb(${("" + t.accent).slice(1)})", inactive_border = "rgb(${("" + t.raised).slice(1)})" } } })`])
        } }
    Timer { id: paintSoon; interval: 400; onTriggered: if (!Quickshell.env("ISLAND_CONF")) Quickshell.execDetached([t.home + "/.local/bin/paint"]) }   // every other app
    Connections { target: quant; function onColorsChanged() { tell.restart() } }
    FileView { id: out; path: t.conf + "/colors.json"; printErrors: false; preload: false }
}
