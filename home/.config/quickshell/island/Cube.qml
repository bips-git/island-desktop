import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// The cube. Alt+Tab turns through windows, Super+Tab through workspaces; let go to choose.
// Pictures are taken once when a side comes round. A quick tap switches without drawing anything.
Scope {
    id: q
    required property var sh
    property bool active: false
    property bool shown: false
    property string mode: "windows"
    property var items: []
    property int target: 0                   // keeps counting, so the cube can turn the same way for ever
    property real pos: 0
    property double endedAt: 0
    readonly property var chosen: items.length ? items[wrap(target)] : null
    Behavior on pos { enabled: q.shown; NumberAnimation { duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.3, 1.25, 0.5, 1, 1, 1] } }

    function wrap(i) { const n = items.length; return n ? ((i % n) + n) % n : 0 }
    readonly property int known: DesktopEntries.applications.values.length     // read here, so the list is ready before the first Alt+Tab
    function icon(e, other) { return known ? Quickshell.iconPath(DesktopEntries.heuristicLookup(e?.wayland?.appId ?? "")?.icon ?? "", other) : "" }
    function isWs(e) { return e?.toplevels !== undefined }
    function step(kind, dir) {
        if (active) { turn(dir); return }
        Hyprland.refreshToplevels()
        if (kind === "windows") { sh.listWindows(); items = sh.windows }
        else {                               // and one empty workspace at the end
            const all = Hyprland.workspaces.values.filter(w => w.id > 0).sort((a, b) => a.id - b.id)
            let n = 1; while (all.some(w => w.id === n)) n++
            items = all.every(w => w.toplevels.values.length) ? all.concat([{ id: n, name: String(n), toplevels: { values: [] } }]) : all
        }
        if (!items.length) return
        sh.menu = ""; sh.open = ""; mode = kind; active = true
        const start = kind === "windows" ? 0 : Math.max(0, items.indexOf(Hyprland.focusedWorkspace))
        pos = start; target = start + (items.length > 1 ? dir : 0)
        soon.restart()
    }
    function turn(d) { target += d; Sfx.play("turn"); if (shown) pos = target }
    // A wheel notch is one step. A two-finger swipe sends dozens of tiny steps: collect them, and turn one side at a time.
    property real swiped: 0
    property double swipedAt: 0
    property double turnedAt: 0
    function scroll(d) {
        const now = Date.now()
        if (!active || !d || now - turnedAt < 300) { swiped = 0; return }
        if (now - swipedAt > 200 || d * swiped < 0) swiped = 0
        swiped += d; swipedAt = now
        if (Math.abs(swiped) < 120) return
        swiped = 0; turnedAt = now; turn(d < 0 ? 1 : -1)
    }
    function pick(i) { let d = wrap(i - target); if (d > items.length / 2) d -= items.length; turn(d) }
    function stop() { soon.stop(); active = false; shown = false; endedAt = Date.now() }
    function done() {
        if (!active) return
        const drawn = shown
        going = chosen; stop()
        if (drawn) after.restart(); else go()
    }
    property var going: null
    function go() { const e = going; going = null; if (e) { if (isWs(e)) sh.goto(e.id); else sh.focusWindow(e) } }
    Timer { id: after; interval: 50; onTriggered: q.go() }       // when the cube closes, Hyprland first gives focus back to the old window
    Component.onCompleted: Hyprland.refreshToplevels()        // the window order, for the very first Alt+Tab
    Timer { id: soon; interval: 90; onTriggered: { q.shown = true; q.pos = q.target } }

    LazyLoader {
        active: q.shown
        PanelWindow {
            id: win
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.namespace: "island-scene"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            readonly property real faceW: Math.round(width * .47)
            readonly property real faceH: Math.round(faceW * height / Math.max(1, width))
            readonly property real rest: -37          // a little of the next side is always in view
            property real zoom: .8
            NumberAnimation on zoom { to: 1; duration: 340; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring }
            property real mx: 0; property real my: 0
            Behavior on mx { SmoothedAnimation { duration: 200; velocity: -1 } }
            Behavior on my { SmoothedAnimation { duration: 200; velocity: -1 } }

            // right, down and front of a side, turned by yaw degrees and seen from slightly above
            function side(yaw, up) {
                const r = Math.PI / 180, t = (yaw + mx * 10) * r, p = (-13 - my * 8) * r, c = Math.cos(t), s = Math.sin(t), cp = Math.cos(p), sp = Math.sin(p), h = faceW / 2
                const eye = a => [a[0] * zoom, (a[1] * cp - a[2] * sp) * zoom, (a[1] * sp + a[2] * cp) * zoom]
                const U = eye([c, 0, -s]), V = eye(up ? [s, 0, c] : [0, 1, 0]), N = eye(up ? [0, -1, 0] : [s, 0, c])
                const at = eye(up ? [0, -faceH / 2, 0] : [h * s, 0, h * c]); at[2] -= h
                return Space.project(U, V, N, at, faceW / 2, (up ? faceW : faceH) / 2, width * .48, height * .43)
            }

            Rectangle {
                anchors.fill: parent; color: Qt.alpha(Qt.darker(Theme.bg, 1.5), .8); focus: true
                NumberAnimation on opacity { from: 0; to: 1; duration: 140 }
                Keys.onPressed: e => {
                    e.accepted = true
                    if (e.key === Qt.Key_Escape) q.stop()
                    else if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(e.key)) q.done()
                    else if ([Qt.Key_Right, Qt.Key_Down, Qt.Key_Tab].includes(e.key)) q.turn(1)
                    else if ([Qt.Key_Left, Qt.Key_Up, Qt.Key_Backtab].includes(e.key)) q.turn(-1)
                }
                Keys.onReleased: e => { if (q.mode === "windows" ? e.key === Qt.Key_Alt : [Qt.Key_Meta, Qt.Key_Super_L].includes(e.key)) q.done() }
                MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: q.stop()
                    onPositionChanged: m => { win.mx = m.x / width * 2 - 1; win.my = m.y / height * 2 - 1 }
                    onWheel: w => q.scroll(Math.abs(w.angleDelta.x) > Math.abs(w.angleDelta.y) ? w.angleDelta.x : w.angleDelta.y) }
            }
            Rectangle {                              // the lid
                width: win.faceW; height: win.faceW; antialiasing: true
                gradient: Gradient { GradientStop { position: 0; color: Theme.bg } GradientStop { position: 1; color: Qt.tint(Theme.bg, Qt.alpha(Theme.accent, .35)) } }
                border { width: 2; color: Qt.alpha(Theme.accent, .7) }
                transform: Matrix4x4 { matrix: win.side(win.rest - q.pos * 90, true) }
                Repeater { model: 3; Rectangle { required property int index; anchors { fill: parent; margins: parent.width * (.12 + index * .12) } antialiasing: true; color: "transparent"; border { width: 2; color: Qt.alpha(Theme.accent, .2 + index * .15) } } }
            }
            Repeater {
                model: 4
                Item {
                    id: face
                    required property int index
                    readonly property int k: index + 4 * Math.round((q.pos + .25 - index) / 4)     // the entry on this side changes while it faces away
                    readonly property var entry: q.items.length ? q.items[q.wrap(k)] : null
                    readonly property bool front: k === q.target
                    readonly property real yaw: (k - q.pos) * 90 + win.rest
                    readonly property real lit: Math.cos(yaw * Math.PI / 180)
                    width: win.faceW; height: win.faceH
                    opacity: lit > .12 ? 1 : 0; enabled: opacity > 0         // not "visible": hidden sides keep their picture
                    transform: Matrix4x4 { matrix: win.side(face.yaw, false) }
                    Rectangle { anchors.fill: parent; color: Theme.bg; antialiasing: true }
                    Item {
                        anchors.fill: parent
                        layer { enabled: true; smooth: true; mipmap: true; textureSize: Qt.size(width * 1.5, height * 1.5) }
                        Image { anchors.fill: parent; source: "file://" + Theme.wallpaper; sourceSize.width: 960; fillMode: Image.PreserveAspectCrop; opacity: q.isWs(face.entry) ? 1 : .3 }
                        Repeater {
                            model: !face.entry ? [] : q.isWs(face.entry) ? face.entry.toplevels.values : [face.entry]
                            Rectangle {
                                required property var modelData
                                readonly property var at: modelData.lastIpcObject?.at ?? [0, 0]
                                readonly property var size: modelData.lastIpcObject?.size ?? [16, 9]
                                readonly property bool many: q.isWs(face.entry)
                                readonly property real fit: many ? face.width / win.width : Math.min((face.width - 30) / size[0], (face.height - 30) / size[1])
                                width: size[0] * fit; height: size[1] * fit
                                x: many ? at[0] * fit : (face.width - width) / 2; y: many ? at[1] * fit : (face.height - height) / 2
                                z: modelData.lastIpcObject?.floating ? 1 : 0; color: Theme.bg
                                Image { anchors.centerIn: parent; visible: !shot.hasContent; width: 64; height: 64; sourceSize: Qt.size(128, 128); source: q.icon(modelData, "application-x-executable") }
                                ScreencopyView { id: shot; anchors.fill: parent; captureSource: modelData.wayland ?? null; live: false }
                            }
                        }
                        Label { anchors.centerIn: parent; visible: q.isWs(face.entry) && !face.entry.toplevels.values.length; text: face.entry?.name ?? ""; font.pixelSize: 120; font.bold: true; style: Text.Outline; styleColor: "#50000000" }
                        Rectangle { anchors.fill: parent; color: "black"; opacity: .55 * (1 - Math.max(0, face.lit)) }
                        Rectangle { anchors.fill: parent; color: "transparent"; border { width: face.front ? 4 : 2; color: face.front ? Theme.accent : Qt.alpha(Theme.accent, .4) } }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { q.pick(q.wrap(face.k)); q.done() } }
                }
            }
            Column {
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 30 }
                spacing: 12
                Label { anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(implicitWidth, win.width * .6); font.pixelSize: 18; text: q.isWs(q.chosen) ? "Workspace " + q.chosen.name + (q.chosen.toplevels.values.length ? "" : ", empty") : q.chosen?.title ?? "" }
                Grid {
                    rows: 1; columnSpacing: 8; anchors.horizontalCenter: parent.horizontalCenter
                    Repeater {
                        model: q.items
                        Rectangle {
                            id: chip
                            required property var modelData
                            required property int index
                            readonly property bool on: index === q.wrap(q.target)
                            width: Math.min(44, win.width * .9 / q.items.length - 8); height: width; radius: 14; color: on ? Theme.accent : Theme.raised
                            Image { anchors { fill: parent; margins: 8 } visible: !q.isWs(chip.modelData); sourceSize: Qt.size(56, 56); source: visible ? q.icon(chip.modelData, "application-x-executable") : "" }
                            Label { anchors.centerIn: parent; visible: q.isWs(chip.modelData); text: visible ? chip.modelData.name : ""; font.bold: true; color: chip.on ? Theme.ink : Theme.fg }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { q.pick(chip.index); q.done() } }
                        }
                    }
                }
            }
        }
    }
}
