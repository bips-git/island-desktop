import QtQuick
import QtQuick.Shapes

// Numerals drawn as single lines, on a 32 high grid
Item {
    id: n
    property string text
    property real size: 20              // height
    property real pen: 3.4              // on the 32 grid
    property color color: Theme.fg
    readonly property var lines: ({ 0: "M5 2H15a3 3 0 0 1 3 3V27a3 3 0 0 1-3 3H5a3 3 0 0 1-3-3V5a3 3 0 0 1 3-3z", 1: "M5 2H11V30", 2: "M2 2H15a3 3 0 0 1 3 3V13a3 3 0 0 1-3 3H5a3 3 0 0 0-3 3V30H18",
        3: "M2 2H15a3 3 0 0 1 3 3V27a3 3 0 0 1-3 3H2M8 16H18", 4: "M3 2V17a3 3 0 0 0 3 3H19M14 11V30", 5: "M18 2H2V14H15a3 3 0 0 1 3 3V27a3 3 0 0 1-3 3H2",
        6: "M17 2H5a3 3 0 0 0-3 3V27a3 3 0 0 0 3 3H15a3 3 0 0 0 3-3V17a3 3 0 0 0-3-3H8", 7: "M2 2H18V7L9 30", 8: "M5 2H15a3 3 0 0 1 3 3V27a3 3 0 0 1-3 3H5a3 3 0 0 1-3-3V5a3 3 0 0 1 3-3zM2 16H18",
        9: "M3 30H15a3 3 0 0 0 3-3V5a3 3 0 0 0-3-3H5a3 3 0 0 0-3 3V15a3 3 0 0 0 3 3H12", ":": "M3 11v.1M3 21v.1", "%": "M5 5v3M18 3L5 29M18 24v3" })
    function step(c) { return c === ":" ? 12 : c === "1" ? 20 : 27 }
    readonly property real units: { let x = -5; for (const c of text) x += step(c); return Math.max(1, x) }
    readonly property string path: {
        let x = 0, o = ""
        for (const c of text) {
            const dx = x                                   // only absolute M, H and L carry an x
            o += (lines[c] ?? "").replace(/([MHL])(\d+)/g, (m, k, v) => k + (+v + dx))
            x += step(c)
        }
        return o
    }
    implicitWidth: units * size / 32; implicitHeight: size
    Shape {
        width: n.units; height: 32; scale: n.size / 32; transformOrigin: Item.TopLeft; preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: n.color; strokeWidth: n.pen; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin; PathSvg { path: n.path } }
    }
}
