import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland

// Visor: the inside of a helmet. Thick in the corners, thin in the middle; the edges of the screen are meters.
Item {
    id: v
    property var sh: null
    readonly property string view: sh?.view ?? "idle"
    readonly property bool lone: sh?.lone ?? false
    readonly property real w: width
    property real edge: view === "open" ? 352 : lone ? 0 : 45
    property real mid: lone ? 0 : 15
    property real bulge: view === "note" ? 58 : view === "osd" ? 40 : 0
    Behavior on edge { NumberAnimation { duration: 480; easing.type: Easing.BezierSpline; easing.bezierCurve: v.view === "open" ? Theme.spring : Theme.settle } }
    Behavior on bulge { NumberAnimation { duration: 360; easing.type: Easing.BezierSpline; easing.bezierCurve: v.view === "idle" ? Theme.settle : Theme.spring } }
    readonly property rect hang: view === "open" || edge > 47 ? Qt.rect(0, 0, w, edge) : bulge > 1 ? Qt.rect(w / 2 - 250, 0, 500, mid + bulge) : Qt.rect(0, 0, 0, 0)
    readonly property real k: Math.max(0, Math.min(1, (edge - 45) / 307))
    function inside(x, y) { const d = Math.min(x, w - x) / w; return d < .2 || (d < .3 && y < edge * .6) }
    function line(up) {
        const c = w / 2, q = w * (.22 - .13 * k), E = edge - up, M = mid - up, a = w * (.16 + .18 * k), b = w * (.17 + .10 * k), z = w * (.28 + .12 * k), B = M + bulge, f = n => n.toFixed(2)
        return `M-4 ${f(E)}C${f(a)} ${f(E)} ${f(b)} ${f(M)} ${f(z)} ${f(M)}L${f(c - q)} ${f(M)}C${f(c - q * .55)} ${f(M)} ${f(c - q * .6)} ${f(B)} ${f(c - q * .2)} ${f(B)}L${f(c + q * .2)} ${f(B)}`
            + `C${f(c + q * .6)} ${f(B)} ${f(c + q * .55)} ${f(M)} ${f(c + q)} ${f(M)}L${f(w - z)} ${f(M)}C${f(w - b)} ${f(M)} ${f(w - a)} ${f(E)} ${f(w + 4)} ${f(E)}`
    }
    Shape {
        anchors.fill: parent; preferredRendererType: Shape.CurveRenderer; visible: !v.lone || v.bulge > 1
        ShapePath { strokeWidth: -1; fillColor: Theme.bg; PathSvg { path: v.line(0) + `L${v.w + 4} -60L-4 -60z` } }
        ShapePath { strokeWidth: 1; strokeColor: Qt.alpha(Theme.fg, .13); fillColor: "transparent"; PathSvg { path: v.line(4) } }
        ShapePath { strokeWidth: 2; strokeColor: Theme.accent; fillColor: "transparent"; PathSvg { path: v.line(0) } }
    }
    Press { id: lc; width: 300; height: 45; enabled: v.view !== "open" && !v.lone; silent: true; onTapped: { Sfx.play("tap"); v.sh.show("settings") } onMenu: v.sh.showAt("notes", lc); onTurned: s => v.sh.setLevel("bright", v.sh.bright + s * .05) }

    // --- corners at rest, turned towards you
    component Corner: Grid {
        rows: 1; y: (40 - height) / 2; verticalItemAlignment: Grid.AlignVCenter; visible: opacity > 0
        opacity: v.view === "open" || v.lone ? 0 : 1 - v.k * 4
    }
    Corner {
        x: 20; columnSpacing: 14
        transform: Rotation { origin.y: 21; axis { x: 0; y: 1; z: 0 } angle: 24; distanceToPlane: 420 }
        Num { text: v.sh?.time ?? ""; size: 22; pen: 3.7 }
        Label { text: v.sh?.day ?? ""; color: Theme.dim; renderType: Text.QtRendering }
        Label { visible: !!v.sh?.player?.isPlaying; width: Math.min(implicitWidth, 92); text: v.sh?.player?.trackTitle ?? ""; color: Theme.accent; font.pixelSize: 14; renderType: Text.QtRendering }
    }
    component Spot: Item {
        id: s
        property string glyph; property string text; property bool faint: false; property bool mark: false; property bool hot: false
        signal tapped()
        signal menu()
        implicitWidth: (s.text ? 24 + sl.implicitWidth : 18) + 14; implicitHeight: 40
        Rectangle { anchors.centerIn: parent; width: parent.width; height: 28; radius: 14; color: Theme.raised; opacity: sp.containsMouse ? 1 : 0 }
        Glyph { x: 7; anchors.verticalCenter: parent.verticalCenter; name: s.glyph; size: 17; color: s.hot ? Theme.warn : s.faint ? Theme.faint : Theme.fg }
        Label { id: sl; visible: s.text !== ""; x: 30; anchors.verticalCenter: parent.verticalCenter; text: s.text; renderType: Text.QtRendering }
        Rectangle { visible: s.mark; width: 7; height: 7; radius: 4; x: 19; y: 9; color: Theme.accent }
        Press { id: sp; anchors.fill: parent; onTapped: s.tapped(); onMenu: s.menu(); onTurned: n => v.sh.turnVolume(n) }
    }
    Corner {
        id: rc
        x: v.w - width - 14
        transform: Rotation { origin.x: rc.width; origin.y: 21; axis { x: 0; y: 1; z: 0 } angle: -24; distanceToPlane: 420 }
        Spot { visible: v.sh?.recording ?? false; glyph: "rec"; hot: true; onTapped: v.sh.tool("rec") }
        Spot { visible: !!v.sh?.player?.isPlaying; glyph: "pause"; onTapped: v.sh.player.togglePlaying(); onMenu: v.sh.player.next() }
        Spot { id: s1; glyph: v.sh?.silent ? "belloff" : "bell"; mark: (v.sh?.notes.length ?? 0) > 0; onTapped: v.sh.showAt("notes", s1); onMenu: v.sh.flip("quiet") }
        Spot { id: s2; glyph: "bt"; faint: !Blue.on; onTapped: v.sh.show("settings"); onMenu: v.sh.menuAt("bt", s2) }
        Spot { id: s3; glyph: "wifi"; faint: !v.sh?.wifiName; onTapped: v.sh.show("settings"); onMenu: v.sh.menuAt("wifi", s3) }
        Spot { glyph: v.sh?.charging ? "bolt" : "bat"; text: (v.sh?.charge ?? 0) + "%"; hot: !!v.sh && !v.sh.charging && v.sh.charge <= 20; onTapped: v.sh.show("settings") }
        Spot { glyph: "off"; onTapped: v.sh.show("power") }
    }

    // --- workspaces along the thin part
    Row {
        anchors.horizontalCenter: parent.horizontalCenter; visible: !v.lone; spacing: 5
        Repeater {
            model: v.sh?.spaces ?? 4
            Item {
                id: dash
                required property int index
                readonly property bool here: index + 1 === v.sh?.ws
                width: here ? 84 : 34; height: 18; Behavior on width { NumberAnimation { duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.settle } }
                Rectangle { anchors.centerIn: parent; anchors.verticalCenterOffset: -2; width: parent.width; height: dash.here ? 6 : dp.containsMouse ? 6 : 4; radius: 3; color: dash.here ? Theme.accent : v.sh?.usedSpaces.includes(dash.index + 1) ? Theme.dim : Theme.faint; Behavior on color { ColorAnimation { duration: 200 } } }
                Press { id: dp; anchors.fill: parent; onTapped: v.sh.goto(dash.index + 1); onTurned: s => v.sh.turnSpace(s) }
            }
        }
    }

    // --- the lens
    Item {
        id: lens
        x: v.w / 2 - 190; width: 380; y: v.mid + 1; height: 56; opacity: Math.min(1, v.bulge / 34); visible: v.bulge > 6
        property string title; property string body; property string was
        readonly property var now: v.sh?.toast ?? null
        onNowChanged: if (now) { title = now.summary || now.appName; body = v.sh.toastText }
        readonly property string live: v.view
        onLiveChanged: if (live === "note" || live === "osd") was = live
        Row { visible: lens.was === "osd"; anchors.horizontalCenter: parent.horizontalCenter; y: 6; spacing: 16
            Glyph { name: v.sh?.levelGlyph ?? "vol"; size: 21 }
            Num { text: Math.round((v.sh?.osd === "bright" ? v.sh.bright : v.sh?.muted ? 0 : v.sh?.volume ?? 0) * 100); size: 21; pen: 3.7 } }
        Label { visible: lens.was === "note"; width: Math.min(implicitWidth, 330); anchors.horizontalCenter: parent.horizontalCenter; y: 3; text: lens.title; font.bold: true }
        Label { visible: lens.was === "note"; width: Math.min(implicitWidth, 250); anchors.horizontalCenter: parent.horizontalCenter; y: 25; text: lens.body; color: Theme.dim }
        Press { anchors.fill: parent; enabled: v.view === "note"; onTapped: v.sh.tapToast(false); onMenu: v.sh.tapToast(true) }
    }

    // --- visor down
    component Pane: Item {
        default property alias inner: inside.data
        width: 332; y: 14; height: 306; opacity: Math.max(0, Math.min(1, (v.edge - 220) / 120)); visible: opacity > 0; enabled: v.view === "open"
        layer { enabled: true; smooth: true; textureSize: Qt.size(width * 2, height * 2) }
        Item { id: inside; x: 6; y: 8; width: 320; height: 290 }      // a clear rim keeps tilted edges smooth
    }
    Loader {
        active: v.edge > 120 || v.view === "open"; anchors.fill: parent
        sourceComponent: Item {
            Component.onCompleted: { v.sh.readBright(); v.sh.readBt() }
            Pane {
                x: 28; transform: Rotation { origin.y: 130; axis { x: 0; y: 1; z: 0 } angle: 16; distanceToPlane: 800 }
                Num { text: v.sh.time; size: 54; pen: 2.5 }
                Label { y: 68; text: v.sh.longDay; color: Theme.dim; renderType: Text.QtRendering }
                Label { y: 90; width: 320; text: v.sh.batteryText; color: Theme.dim; renderType: Text.QtRendering }
                Modes { y: 122; width: 280 }
                Media { x: -8; y: 160; width: 288; visible: !!v.sh.player; player: v.sh.player }
                Entry { x: -12; y: v.sh.player ? 228 : 166; width: 232; glyph: "bell"; text: v.sh.notes.length ? v.sh.notes.length + (v.sh.notes.length === 1 ? " notification" : " notifications") : "No notifications"; onClicked: v.sh.show("notes") }
            }
            Pane {
                x: v.w - 360; transform: Rotation { origin.x: 320; origin.y: 130; axis { x: 0; y: 1; z: 0 } angle: -16; distanceToPlane: 800 }
                Level { x: 20; width: 300; glyph: v.sh.muted ? "mute" : "vol"; value: v.sh.muted ? 0 : v.sh.volume; word: v.sh.muted ? "Muted" : ""; onMoved: n => v.sh.setLevel("vol", n); onGlyphClicked: v.sh.toggleMute() }
                Level { x: 20; y: 42; width: 300; glyph: "sun"; value: v.sh.bright; onMoved: n => v.sh.setLevel("bright", n) }
                Repeater { model: 4; Quick { required property int index; sh: v.sh; item: v.sh.quick[index]; x: 36 + index * 75; y: 90 } }
                Repeater { model: 6; Tool { required property int index; readonly property var tool: v.sh.tools[index]; width: 78; x: 86 + (index % 3) * 78; y: 162 + Math.floor(index / 3) * 58; glyph: tool.glyph; text: tool.text; hot: tool.hot ?? false; onTapped: v.sh.use(tool.k) } }
            }
        }
    }

    // --- the screen's edges: brightness left, volume right, in the gap beside the windows
    Variants {
        model: [0, 1]
        PanelWindow {
            id: side
            required property int modelData
            readonly property int index: modelData
            readonly property real value: index ? v.sh?.muted ? 0 : v.sh?.volume ?? 0 : v.sh?.bright ?? 0
            anchors { top: true; bottom: true; left: index === 0; right: index === 1 }
            margins { top: 64; bottom: 24; left: 3; right: 3 }
            implicitWidth: 4; exclusionMode: ExclusionMode.Ignore; color: "transparent"; mask: Region {}
            visible: !!v.sh && !v.lone
            WlrLayershell.layer: WlrLayer.Top; WlrLayershell.namespace: "island"
            Rectangle { anchors.fill: parent; radius: 2; color: Qt.alpha(Theme.bg, .75) }
            Rectangle { width: 4; radius: 2; anchors.bottom: parent.bottom; color: Theme.accent; height: parent.height * Math.min(1, side.value); Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } } }
        }
    }
    Component.onCompleted: Qt.callLater(() => sh?.readBright())
}
