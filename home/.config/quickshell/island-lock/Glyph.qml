import QtQuick
import QtQuick.Shapes

// Small line icons, drawn on a 24 x 24 grid
Item {
    id: g
    property string name
    property color color: Theme.fg
    property real size: 18
    property string path              // instead of a name
    property real pen: 1.9
    property color fill: "transparent"
    readonly property var paths: ({
        wifi: "M2 9a15 15 0 0 1 20 0M5.5 12.5a10 10 0 0 1 13 0M9 16a5 5 0 0 1 6 0M12 19.5v.1",
        bt: "M7 7l10 10-5 4V3l5 4L7 17",
        bell: "M6 16V11a6 6 0 0 1 12 0v5l2 2H4zM10 21h4",
        vol: "M4 9v6h4l5 4V5L8 9zM16.5 9a4 4 0 0 1 0 6",
        mute: "M4 9v6h4l5 4V5L8 9zM17 9.5l5 5M22 9.5l-5 5",
        sun: "M8 12a4 4 0 1 0 8 0a4 4 0 1 0-8 0M12 2v2M12 20v2M2 12h2M20 12h2M5 5l1.4 1.4M17.6 17.6L19 19M19 5l-1.4 1.4M6.4 17.6L5 19",
        find: "M5 11a6 6 0 1 0 12 0a6 6 0 1 0-12 0M16 16l5 5",
        app: "M8 4h8a4 4 0 0 1 4 4v8a4 4 0 0 1-4 4H8a4 4 0 0 1-4-4V8a4 4 0 0 1 4-4z",
        lock: "M7 11h10a2 2 0 0 1 2 2v5a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2v-5a2 2 0 0 1 2-2zM8 11V8a4 4 0 0 1 8 0v3",
        moon: "M20 14A8 8 0 1 1 10 4a7 7 0 0 0 10 10z",
        out: "M14 4h5v16h-5M4 12h11M11 8l4 4-4 4",
        restart: "M20 12a8 8 0 1 1-2.5-5.8M20 3v4h-4",
        off: "M12 3v9M6.5 7a8 8 0 1 0 11 0",
        bolt: "M13 3L5 14h6l-1 7 8-11h-6z",
        belloff: "M8.5 6.2A6 6 0 0 1 18 11v4M6 11v5l-2 2h13M10 21h4M4 4l16 16",
        picture: "M6 4h12a3 3 0 0 1 3 3v10a3 3 0 0 1-3 3H6a3 3 0 0 1-3-3V7a3 3 0 0 1 3-3zM3 17l5-5 4 4 3-3 6 5M15 8.5v.1",
        camera: "M4 8h3l2-3h6l2 3h3v11H4zM8.5 13a3.5 3.5 0 1 0 7 0a3.5 3.5 0 1 0-7 0",
        rec: "M4 12a8 8 0 1 0 16 0a8 8 0 1 0-16 0M10 12a2 2 0 1 0 4 0a2 2 0 1 0-4 0",
        drop: "M12 3c4 5 6 8 6 11a6 6 0 0 1-12 0c0-3 2-6 6-11z",
        keys: "M5 6h14a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2zM7 10v.1M12 10v.1M17 10v.1M8 14h8",
        sum: "M5 9h14M5 15h14", web: "M3 12a9 9 0 1 0 18 0a9 9 0 1 0-18 0M3 12h18M12 3c3 3 3.500 6 3.500 9s-.5 6-3.500 9c-3-3-3.500-6-3.500-9s.5-6 3.500-9",
        play: "M8 5l11 7-11 7z", pause: "M8 5v14M16 5v14", fwd: "M6 5l9 7-9 7zM18 5v14", rew: "M18 5l-9 7 9 7zM6 5v14",
        ear: "M4 15v-3a8 8 0 0 1 16 0v3M4 14h3v6H6a2 2 0 0 1-2-2zM20 14h-3v6h1a2 2 0 0 0 2-2z", phone: "M9 3h6a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H9a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2zM11 18h2",
        mouse: "M12 3a6 6 0 0 1 6 6v6a6 6 0 0 1-12 0V9a6 6 0 0 1 6-6zM12 7v3", pad: "M8 7h8a6 6 0 0 1 5 9c-1 2-3 2-4 0l-1-2H8l-1 2c-1 2-3 2-4 0a6 6 0 0 1 5-9zM8 10v2M7 11h2M16 11v.1",
        bat: "M4 7h13a2 2 0 0 1 2 2v6a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V9a2 2 0 0 1 2-2zM22 11v2", set: "M3 17a9 9 0 0 1 18 0M1 17h22M12 3v2M4 7l1 1M20 7l-1 1M8 21h8", chat: "M5 5h14a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2h-8l-5 4v-4H5a2 2 0 0 1-2-2V7a2 2 0 0 1 2-2z",
        style: "M3 8c5 0 4-3 9-3s4 3 9 3M3 13c5 0 4-3 9-3s4 3 9 3M3 18c5 0 4-3 9-3s4 3 9 3", next: "M9 5l7 7-7 7", back: "M15 5l-7 7 7 7", check: "M5 12.5l4.5 4.5L19 7.5"
    })
    implicitWidth: size; implicitHeight: size
    Shape {
        width: 24; height: 24
        scale: g.size / 24; transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: g.color; strokeWidth: g.pen; fillColor: g.fill
            capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
            PathSvg { path: g.path || (g.paths[g.name] ?? g.paths.app) }
        }
    }
}
