import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// Power menu: the planet of the bar and the lock screen, with the five actions as moons around it.
// One bright point on its rim runs to the chosen moon. Log out, restart and shut down need a second press.
// The light is drawn once into pictures (corona.frag); moving only slides and fades them.
PanelWindow {
    id: win
    required property var sh
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "island-scene"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    readonly property string lockBin: Theme.home + "/.local/bin/lock-screen"
    // systemd (Arch) has these in systemctl; elogind (Gentoo/OpenRC) in loginctl
    function system(verb) { return ["sh", "-c", 'command -v systemctl >/dev/null && exec systemctl "$1" || exec loginctl "$1"', "power", verb] }
    readonly property color red: "#ff6a4a"
    readonly property color blue: "#8fb2ff"
    readonly property var acts: [
        { name: "Lock", icon: "lock", tone: Theme.accent, hint: "Your apps keep running.", run: ["sh", "-c", "sleep .1; exec " + lockBin] },
        { name: "Sleep", icon: "moon", tone: blue, hint: "Locks first. Your apps stay open.", run: [lockBin, "suspend"] },
        { name: "Log out", icon: "out", tone: Theme.accent, ask: true, hint: closes, run: null },
        { name: "Restart", icon: "restart", tone: Theme.accent, ask: true, hint: closes, run: win.system("reboot") },
        { name: "Shut down", icon: "off", tone: red, ask: true, hint: closes, run: win.system("poweroff") }
    ]
    readonly property int total: Hyprland.toplevels.values.length
    readonly property string closes: total === 0 ? "No windows are open." : (total === 1 ? "1 window" : total + " windows") + " will close. Save your work first."
    property int sel: 0
    readonly property var act: acts[sel]
    property bool armed: false
    property bool firing: false
    property bool leaving: false
    property real p: 0                       // the last scene: 0 to 1
    function choose(i) { i = (i + 5) % 5; if (firing || leaving || i === sel) return; armed = false; sel = i; Sfx.note(i / 7 + .02); pulse.restart() }
    function go(i) {
        if (firing || leaving) return
        choose(i)
        if (act.ask && !armed) { armed = true; Sfx.play("dialog-warning"); pulse.restart(); return }
        firing = true; if (sel > 1) Sfx.play("service-logout"); last.start()
    }
    function close() { if (firing || leaving) return; leaving = true; arrive.stop(); away.start() }
    NumberAnimation { id: away; target: win; property: "enter"; to: 0; duration: 170; easing.type: Easing.InCubic; onFinished: win.sh.power = false }
    NumberAnimation { id: last; target: win; property: "p"; to: 1; duration: [260, 480, 560, 820, 720][win.sel]; easing.type: Easing.InOutQuad
        onFinished: {
            const a = win.act, s = win.sh, test = !!Quickshell.env("ISLAND_CONF")
            if (win.sel === 0) s.power = false; else hold.start()        // the others stay dark until the system has taken over
            if (test) console.log("test only:", a.name)
            else if (a.run) Quickshell.execDetached(a.run); else s.logout()
        } }
    Timer { id: hold; interval: win.sel === 1 ? 1600 : 9000; onTriggered: win.sh.power = false }        // also if nothing came of it

    property real enter: 0
    NumberAnimation { id: arrive; target: win; property: "enter"; to: 1; duration: 520; easing.type: Easing.OutCubic }
    FrameAnimation { running: !arrive.running && win.enter === 0 && !win.leaving; onTriggered: if (currentFrame > 2) arrive.start() }      // once the light has been drawn
    property real kick: 0
    NumberAnimation { id: pulse; target: win; property: "kick"; from: 1; to: 0; duration: 460; easing.type: Easing.OutCubic }
    property real mx: 0; property real my: 0         // mouse, -1..1 across the screen: the light leans towards it
    Behavior on mx { SmoothedAnimation { duration: 320; velocity: -1 } }
    Behavior on my { SmoothedAnimation { duration: 320; velocity: -1 } }
    function aim(x, y) { mx = x / width * 2 - 1; my = y / height * 2 - 1 }
    function part(a, b, x) { const t = Math.max(0, Math.min(1, (x - a) / (b - a))); return t * t * (3 - 2 * t) }
    function spot(i) { return 90 + (2 - i) * 29 }                   // where moon i stands, in degrees, 90 = below the planet

    // how bright, and how dark behind it
    readonly property real dusk: [1 - p, 1, 1, 1, 1][sel]
    readonly property real light: part(.15, 1, enter) * (1 - [p, p, p * .2, part(.6, 1, p), part(0, .75, p)][sel])
    readonly property real night: sel === 0 ? 0 : sel === 2 ? part(.7, 1, p) : part(sel === 3 ? .6 : .35, 1, p)

    Item {
        id: back
        anchors.fill: parent; focus: true
        Keys.onPressed: e => {
            e.accepted = true
            if (e.key === Qt.Key_Escape) { if (win.armed && !win.firing) win.armed = false; else win.close() }
            else if ([Qt.Key_Right, Qt.Key_Tab, Qt.Key_Down].includes(e.key)) win.choose(win.sel + 1)
            else if ([Qt.Key_Left, Qt.Key_Backtab, Qt.Key_Up].includes(e.key)) win.choose(win.sel - 1)
            else if (e.isAutoRepeat) return          // holding a key must not confirm
            else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_5) win.go(e.key - Qt.Key_1)
            else if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(e.key)) win.go(win.sel)
        }
        Rectangle { anchors.fill: parent; color: Qt.rgba(Theme.bg.r * .3, Theme.bg.g * .3, Theme.bg.b * .34, 1); opacity: .9 * Math.min(1, win.enter * 1.6) * win.dusk }
        MouseArea {
            id: bg
            property real turned: 0
            anchors.fill: parent; hoverEnabled: true; onPositionChanged: m => win.aim(m.x, m.y); onClicked: win.armed ? win.armed = false : win.close()
            onWheel: w => { turned += w.angleDelta.y / 120; if (Math.abs(turned) >= 1) { win.choose(win.sel - Math.sign(turned)); turned = 0 } }
        }

        Item {
            id: stage
            width: 1280; height: 720; anchors.centerIn: parent; scale: Math.min(parent.width / 1280, parent.height / 720)
            readonly property real r: 150
            readonly property real cx: 640
            readonly property real cy: 300
            // shut down: everything falls into one point. lock: the planet steps back
            readonly property real size: (.8 + .2 * win.enter) * (win.sel === 4 ? 1 - win.part(.1, .85, win.p) : win.sel === 0 ? 1 - .25 * win.p : 1)

            component Light: Item {
                id: li
                property color tint
                property real share
                x: -40 + win.mx * 15; y: -40 + win.my * 12; width: 1360; height: 800
                transform: Scale { origin { x: stage.cx + 40; y: stage.cy + 40 } xScale: stage.size * (1 + .05 * win.kick); yScale: xScale }
                Behavior on share { NumberAnimation { duration: 260 } }
                ShaderEffect { id: gen; anchors.fill: parent; visible: false; blending: false; fragmentShader: "corona.frag.qsb"
                    property color tint: li.tint
                    property real aspect: 1.7
                    property real rim: 150 / 800
                    property real cy: 340 / 800
                    onTintChanged: once.scheduleUpdate() }
                ShaderEffectSource { id: once; anchors.fill: parent; sourceItem: gen; live: false; smooth: true; textureSize: Qt.size(1360, 800)
                    opacity: Math.max(.004, win.light * li.share * (.8 + .2 * win.kick)) }
            }
            function soft(c) { return Qt.rgba(c.r * .7 + .3, c.g * .7 + .3, c.b * .7 + .3, 1) }
            Light { tint: stage.soft(Theme.accent); share: win.sel === 1 || win.sel === 4 ? 0 : 1 }
            Light { tint: win.blue; share: win.sel === 1 ? .62 : 0 }
            Light { tint: win.red; share: win.sel === 4 ? .95 : 0 }

            Item {                           // the planet and what is written on it
                x: stage.cx; y: stage.cy; scale: stage.size; opacity: win.part(0, .4, win.enter) * (win.sel === 0 ? 1 - win.p : 1)
                Rectangle { x: -stage.r; y: -stage.r; width: stage.r * 2; height: width; radius: stage.r; antialiasing: true; color: Qt.rgba(Theme.bg.r * .24, Theme.bg.g * .24, Theme.bg.b * .28, 1) }
                // asked once: the light closes around the rim
                Shape {
                    id: ring
                    property real turn: win.armed || win.firing && win.act.ask ? 1 : 0
                    Behavior on turn { NumberAnimation { duration: 380; easing.type: Easing.OutCubic } }
                    visible: turn > 0; preferredRendererType: Shape.CurveRenderer
                    ShapePath { strokeColor: win.act.tone; strokeWidth: 3.5; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                        PathAngleArc { centerX: 0; centerY: 0; radiusX: stage.r - 9; radiusY: stage.r - 9; startAngle: bead.angle - 180 * ring.turn; sweepAngle: 360 * ring.turn } }
                }
                Item {
                    opacity: 1 - Math.min(1, win.p * 3); visible: opacity > 0
                    Glyph { x: -17; y: -88; size: 34; pen: 1.7; name: win.act.icon; color: win.act.tone }
                    Label { x: -130; width: 260; y: -34; horizontalAlignment: Text.AlignHCenter; font { pixelSize: 31; bold: true } renderType: Text.QtRendering; text: win.act.name }
                    Label { x: -108; width: 216; y: 14; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; maximumLineCount: 4; font.pixelSize: 15; renderType: Text.QtRendering; color: win.armed ? win.act.tone : Theme.dim; text: win.armed ? "Press again to " + win.act.name.toLowerCase() + ".\n" + win.closes : win.act.hint }
                }
            }

            MouseArea { x: stage.cx - stage.r; y: stage.cy - stage.r; width: stage.r * 2; height: width; hoverEnabled: true; onPositionChanged: e => { const q = mapToItem(back, e.x, e.y); win.aim(q.x, q.y) } }      // a click on the planet is not "outside"
            // the bright point that runs along the rim
            Glow {
                id: bead
                property real aim: win.spot(win.sel)
                Behavior on aim { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                readonly property real angle: aim + (win.sel === 3 ? 720 * win.p * win.p : 0)
                readonly property real a: angle * Math.PI / 180
                width: 210 * (1 + .5 * win.kick + (win.sel === 2 ? 4.5 * win.p * win.p : 0)) * Math.max(.2, stage.size); height: width
                x: stage.cx + Math.cos(a) * stage.r * stage.size - width / 2; y: stage.cy + Math.sin(a) * stage.r * stage.size - height / 2
                opacity: win.part(.5, 1, win.enter) * (1 - [win.p, win.p, win.part(.45, .95, win.p), win.part(.7, 1, win.p), win.part(.8, 1, win.p)][win.sel]); visible: opacity > 0
                tint: win.sel === 4 ? "#ffd2c4" : win.sel === 1 ? "#dde8ff" : "#fff1dc"; core: 110; haze: 8
            }

            Repeater {                       // the moons
                model: win.acts
                Item {
                    id: moon
                    required property var modelData
                    required property int index
                    readonly property bool on: win.sel === index
                    readonly property real a: win.spot(index) * Math.PI / 180
                    readonly property real out_: win.part(.12 + index * .05, .72 + index * .06, win.enter)         // they come out from behind the planet
                    readonly property real far: stage.r + (248 - stage.r) * out_ - 60 * win.p
                    x: stage.cx + Math.cos(a) * far; y: stage.cy + Math.sin(a) * far; opacity: out_ * Math.max(0, 1 - win.p * 2.2); visible: opacity > 0
                    scale: m.pressed ? .9 : on ? 1.16 : 1
                    Behavior on scale { NumberAnimation { duration: 280; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
                    Rectangle {
                        x: -31; y: -31; width: 62; height: 62; radius: 31; antialiasing: true
                        color: moon.on ? moon.modelData.tone : Theme.bg; border { width: 1.5; color: moon.on ? moon.modelData.tone : Theme.raised }
                        Behavior on color { ColorAnimation { duration: 180 } }
                        Glyph { anchors.centerIn: parent; size: 25; name: moon.modelData.icon; color: moon.on ? Theme.ink : Theme.fg }
                    }
                    Label { x: -60; width: 120; y: 42; horizontalAlignment: Text.AlignHCenter; text: moon.modelData.name; font { pixelSize: 15; bold: moon.on } color: moon.on ? Theme.fg : Theme.dim; renderType: Text.QtRendering }
                    MouseArea { id: m; x: -46; y: -40; width: 92; height: 106; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; enabled: win.enter > .6
                        onEntered: win.choose(moon.index); onClicked: win.go(moon.index)
                        onPositionChanged: e => { const q = mapToItem(back, e.x, e.y); win.aim(q.x, q.y) } }
                }
            }
        }
        Rectangle { anchors.fill: parent; color: "black"; opacity: win.night; visible: opacity > 0 }
    }
}
