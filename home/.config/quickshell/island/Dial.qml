import QtQuick
import QtQuick.Shapes

// Moon dial: the edge of a planet. Workspaces are moons on its left, everything else on its right.
// The ruler on the rim is the minute of the hour, or the level that is being changed.
Item {
    id: d
    property var sh: null
    readonly property string view: sh?.view ?? "idle"
    readonly property real r: 560
    property real depth: ({ idle: 36, osd: 44, note: 86, open: 340 })[view]
    Behavior on depth { NumberAnimation { duration: 460; easing.type: Easing.BezierSpline; easing.bezierCurve: d.view === "idle" ? Theme.settle : Theme.spring } }
    readonly property real cx: width / 2
    readonly property real cy: depth - r
    readonly property rect hang: depth < 47 && !sh?.lone ? Qt.rect(0, 0, 0, 0) : Qt.rect(cx - 520, 0, 1040, depth + 16)
    function px(deg, rad) { return cx - Math.sin(deg * Math.PI / 180) * rad }      // degrees from the lowest point, left is positive
    function py(deg, rad) { return cy + Math.cos(deg * Math.PI / 180) * rad }
    readonly property bool full: depth > 120
    function inside(x, y) { return Math.hypot(x - cx, y - cy) < r + 30 }

    component Moon: Item {
        id: m
        property real deg
        property string glyph
        property string word
        property bool lit: false
        property bool faint: false
        property bool mark: false
        property bool hot: false
        signal tapped()
        signal menu()
        signal turned(real steps)
        width: 22; height: 22; x: d.px(deg, d.r + 17) - 11; y: d.py(deg, d.r + 17) - 11
        Rectangle { anchors.fill: parent; radius: 11; color: m.lit ? Theme.accent : Theme.bg; border { width: 1.5; color: p.containsMouse || m.lit ? Theme.accent : Theme.raised }
            scale: p.pressed ? .85 : p.containsMouse ? 1.14 : 1; Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
            Behavior on color { ColorAnimation { duration: 200 } }
            Glyph { visible: m.glyph !== ""; anchors.centerIn: parent; name: m.glyph || "app"; size: 13; pen: 2.2; color: m.hot ? Theme.warn : m.faint ? Theme.faint : Theme.fg }
            Label { visible: m.word !== ""; anchors.centerIn: parent; text: m.word; font { pixelSize: 13; bold: true } color: m.lit ? Theme.ink : m.faint ? Theme.faint : Theme.fg } }
        Rectangle { width: 8; height: 8; radius: 4; x: 16; y: -1; color: Theme.accent; border { width: 1; color: Theme.bg } scale: m.mark ? 1 : 0; Behavior on scale { NumberAnimation { duration: 260 } } }
        Press { id: p; anchors { fill: parent; margins: -3 } onTapped: m.tapped(); onMenu: m.menu(); onTurned: s => m.turned(s) }
    }

    // the planet
    Rectangle { x: d.cx - d.r; y: d.cy - d.r; width: d.r * 2; height: width; radius: d.r; color: Theme.bg; border { width: 1.5; color: Theme.raised } antialiasing: true }
    Item {
        x: d.cx; y: d.cy
        readonly property real value: band.grabbed ? (band.grabbed === "bright" ? d.sh.bright : d.sh.volume) * 100 : d.view === "osd" ? d.sh.level * 100 : d.sh?.date.getMinutes() ?? 0
        rotation: value * .9
        Behavior on rotation { RotationAnimation { duration: band.grabbed ? 90 : 420; direction: RotationAnimation.Shortest; easing.type: Easing.OutCubic } }
        Repeater {      // the ring has 400 marks, every fifth longer
            model: [[false, 7, Theme.faint], [true, 10, Theme.dim]]
            Shape {
                required property var modelData
                preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: modelData[2]; strokeWidth: 1.4; fillColor: "transparent"
                    PathSvg { path: { let o = ""; for (let i = 0; i < 400; i++) if ((i % 5 === 0) === modelData[0]) { const a = i * .9 * Math.PI / 180, s = Math.sin(a), c = Math.cos(a), f = n => n.toFixed(2)
                        o += `M${f(s * (d.r - 3))} ${f(c * (d.r - 3))}L${f(s * (d.r - modelData[1]))} ${f(c * (d.r - modelData[1]))}` } return o } } }
            }
        }
    }
    Rectangle { width: 3; height: 11; radius: 1.5; x: d.cx - 1.5; y: d.depth - 11; color: Theme.accent }
    Press { silent: true; x: d.cx - 165; width: 330; height: Math.min(d.depth - 2, 90); enabled: !d.full
        onTapped: { Sfx.play("tap"); d.view === "note" ? d.sh.tapToast(false) : d.sh.show("settings") }
        onMenu: d.view === "note" ? d.sh.tapToast(true) : d.sh.show("notes")
        onTurned: s => d.sh.turnVolume(s) }

    // workspaces: four moons in sight, the orbit turns when there are more
    Item {
        anchors.fill: parent; visible: !d.sh?.lone
        property int first: 1
        readonly property int ws: d.sh?.ws ?? 1
        readonly property int count: d.sh?.spaces ?? 4
        function follow() { if (ws < first) first = ws; else if (ws > first + 3) first = ws - 3; first = Math.max(1, Math.min(first, count - 3)) }
        onWsChanged: follow()
        onCountChanged: follow()
        id: orbit
        property real turn: first
        Behavior on turn { NumberAnimation { duration: 380; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.settle } }
        Repeater {
            model: orbit.count
            Moon {
                required property int index
                readonly property int n: index + 1
                readonly property real slot: n - orbit.turn
                deg: 12 + (3 - slot) * 2.9; word: n; lit: n === orbit.ws; faint: !lit && !(d.sh?.usedSpaces.includes(n) ?? false)
                opacity: Math.max(0, Math.min(1, 1 + slot, 4 - slot)); visible: opacity > 0
                onTapped: d.sh.goto(n); onTurned: s => d.sh.turnSpace(s)
            }
        }
    }
    Repeater {
        model: !d.sh ? [] : ["wifi", "bt", "bell", "off"].concat(d.sh.player?.isPlaying ? ["pause"] : []).concat(d.sh.recording ? ["rec"] : [])
        Moon {
            id: st
            required property string modelData
            required property int index
            visible: !d.sh.lone
            deg: -11.5 - index * 2.55; glyph: modelData === "bell" && d.sh.silent ? "belloff" : modelData
            hot: modelData === "rec"; mark: modelData === "bell" && d.sh.notes.length > 0
            faint: modelData === "wifi" ? !d.sh.wifiName : modelData === "bt" && !Blue.on
            onTapped: d.sh.tapIcon(modelData, st)
            onMenu: d.sh.menuIcon(modelData, st)
            onTurned: s => d.sh.turnVolume(s)
        }
    }

    // --- at rest
    component Face: Item { property bool on; width: 420; height: 34; x: d.cx - 210; opacity: on ? 1 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 160 } } }
    Face {
        on: d.view === "idle" && !d.full; y: d.depth - 36
        Num { text: d.sh?.time ?? ""; size: 18; pen: 4; x: 210 - width / 2; y: 5 }
        Label { text: d.sh?.day ?? ""; x: 122 - width / 2; y: 5; font.pixelSize: 14; color: Theme.dim }
        Label { text: (d.sh?.charge ?? 0) + "%"; x: 298 - width / 2; y: 5; font.pixelSize: 14; color: d.sh && !d.sh.charging && d.sh.charge <= 20 ? Theme.warn : d.sh?.charging ? Theme.accent : Theme.fg }
    }
    Face {
        on: d.view === "osd" && !d.full; y: d.depth - 40
        Num { text: Math.round((d.sh?.level ?? 0) * 100); size: 20; pen: 4; x: 222 - width / 2; y: 5 }
        Glyph { name: d.sh?.levelGlyph ?? "vol"; size: 20; x: 168; y: 5 }
    }
    Face {
        id: note
        on: d.view === "note" && !d.full; y: d.depth - 74
        property string title; property string body; property string pic       // kept while it fades
        readonly property var now: d.sh?.toast ?? null
        onNowChanged: if (now) { title = now.summary || now.appName; body = d.sh.toastText; pic = d.sh.toastPic }
        Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
            Image { width: 20; height: 20; visible: status === Image.Ready; source: note.pic; sourceSize: Qt.size(40, 40); fillMode: Image.PreserveAspectCrop; asynchronous: true }
            Label { text: note.title; font.bold: true; width: Math.min(implicitWidth, 380) } }
        Label { y: 26; anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(implicitWidth, 400); text: note.body; color: Theme.dim }
    }

    // --- sunk into view
    Loader {
        active: d.full || d.view === "open"; width: d.width; height: 340; enabled: d.view === "open"; y: d.depth - 340
        opacity: Math.max(0, Math.min(1, (d.depth - 170) / 130))
        sourceComponent: Item {
            id: big
            readonly property real cy0: 340 - d.r
            function at(deg, rad) { return Qt.point(d.cx - Math.sin(deg * Math.PI / 180) * rad, cy0 + Math.cos(deg * Math.PI / 180) * rad) }
            Component.onCompleted: { d.sh.readBright(); d.sh.readBt() }
            Num { text: d.sh.time; size: 42; pen: 2.9; x: d.cx - width / 2; y: 22 }
            Label { text: d.sh.longDay; color: Theme.dim; x: d.cx - width / 2; y: 78
                MouseArea { anchors { fill: parent; margins: -6 } cursorShape: Qt.PointingHandCursor; onClicked: d.sh.show("notes") } }
            Media { visible: !!d.sh.player; player: d.sh.player; width: 290; x: d.cx - 420; y: 36 }
            Modes { width: 250; x: d.cx + 145; y: 42 }
            Label { width: 250; x: d.cx + 145; y: 80; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 13; color: Theme.dim; text: d.sh.batteryText }
            Repeater { model: 4
                Quick { required property int index; readonly property point p: big.at(16.5 - index * 11, 372); sh: d.sh; item: d.sh.quick[index]; size: 44; x: p.x - 22; y: p.y - 22 } }
            Repeater {
                model: 6
                Item { id: tl
                    required property int index
                    readonly property var tool: d.sh.tools[index]
                    readonly property point p: big.at([40.5, 33.5, 26.5, -26.5, -33.5, -40.5][index], 503)
                    x: p.x - 18; y: p.y - 18; width: 36; height: 36
                    Rectangle { anchors.fill: parent; radius: 18; color: tp.containsMouse ? Theme.raised : "transparent"; border { width: 1.5; color: Theme.raised } }
                    Glyph { anchors.centerIn: parent; size: 18; name: tl.tool.glyph; color: tl.tool.hot ? Theme.warn : Theme.fg }
                    Label { visible: tp.containsMouse; text: tl.tool.text; font.pixelSize: 13; x: 18 - width / 2; y: -20; color: Theme.dim }
                    Press { id: tp; anchors.fill: parent; onTapped: d.sh.use(tl.tool.k) }
                }
            }
            Repeater {
                model: [["bright", 486, "sun"], ["vol", 520, "vol"]]
                Item {
                    id: lv
                    required property var modelData
                    readonly property real value: modelData[0] === "bright" ? d.sh.bright : d.sh.muted ? 0 : d.sh.volume
                    readonly property point start: big.at(20, modelData[1])
                    x: 0; y: 0; width: d.width; height: 340
                    Shape {
                        anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                        ShapePath { strokeColor: Theme.raised; strokeWidth: 27; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                            PathAngleArc { centerX: d.cx; centerY: big.cy0; radiusX: lv.modelData[1]; radiusY: lv.modelData[1]; startAngle: 110; sweepAngle: -40 } }
                        ShapePath { strokeColor: Theme.accent; strokeWidth: 27; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                            PathAngleArc { centerX: d.cx; centerY: big.cy0; radiusX: lv.modelData[1]; radiusY: lv.modelData[1]; startAngle: 110; sweepAngle: -40 * Math.max(.004, Math.min(1, lv.value)) } }
                    }
                    Glyph { x: lv.start.x - 8; y: lv.start.y - 8; size: 16; color: Theme.ink; name: lv.modelData[0] === "vol" && d.sh.muted ? "mute" : lv.modelData[2] }
                }
            }
        }
    }
    MouseArea {       // both arcs: which one is decided by how far from the planet's middle you press
        id: band
        property string grabbed: ""
        property bool onGlyph: false
        enabled: d.view === "open"; x: d.cx - 205; width: 410; y: d.depth - 130; height: 120
        function polar(e) { const x = band.x + e.x - d.cx, y = band.y + e.y - d.cy; return [Math.hypot(x, y), Math.atan2(x, y) * 180 / Math.PI] }
        function which(rad) { return rad > 471 && rad < 503 ? "bright" : rad >= 503 && rad < 536 ? "vol" : "" }
        function move(e) { d.sh.setLevel(grabbed, (polar(e)[1] + 20) / 40) }
        onPressed: e => { const p = polar(e); grabbed = which(p[0]); if (!grabbed || Math.abs(p[1]) > 22) { grabbed = ""; e.accepted = false; return } onGlyph = p[1] < -18.6; if (!onGlyph) move(e) }
        onPositionChanged: e => { if (!grabbed) return; if (polar(e)[1] > -17.5) onGlyph = false; if (!onGlyph) move(e) }
        onReleased: { if (onGlyph && grabbed === "vol") d.sh.toggleMute(); grabbed = "" }
        onCanceled: grabbed = ""
        onWheel: w => { const k = which(polar(w)[0]); if (k) d.sh.setLevel(k, (k === "vol" ? d.sh.volume : d.sh.bright) + w.angleDelta.y / 120 * .05) }
    }
}
