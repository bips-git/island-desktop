pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The colours the island worked out. If the file is missing or broken, the defaults are used.
Singleton {
    id: t
    property var c: { try { return JSON.parse(f.text()) } catch (e) { return {} } }
    FileView { id: f; path: Quickshell.env("HOME") + "/.config/island/colors.json"; blockLoading: true; printErrors: false }
    readonly property string wallpaper: c.wallpaper ?? ""
    readonly property color bg: c.bg ?? "#1d2a33"
    readonly property color fg: c.fg ?? "#eaf2f2"
    readonly property color dim: c.dim ?? "#a9bcc4"
    readonly property color accent: c.accent ?? "#8fd6bd"
    readonly property color warn: "#f0a58f"
    readonly property string font: "Fantasque Sans Mono"
    readonly property int speed: 240
}
