import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland

// Gate: the polkit password prompt (pkexec, NetworkManager, power settings...).
// A vault iris in the middle of the screen. Each typed character lights a sector of the tick ring,
// the inner arcs spin up while the password is checked, the iris opens when it is right and
// glitches red when it is wrong. Exists only while a request is open; nothing moves otherwise.
PanelWindow {
    id: win
    required property var flow                  // Quickshell AuthFlow (or a stand-in for tests)
    signal finished()
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "island-gate"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    readonly property color red: "#ff5d4a"
    readonly property color cyan: "#7fe3ff"
    readonly property string user: Quickshell.env("USER")
    readonly property int typed: field.text.length
    property string state_: "ask"               // ask, check, wrong, open, gone
    property real enter: 0
    property real spin: 0                       // extra rotation speed while checking
    property real glitch: 0
    property real burst: 0                      // the iris opening
    readonly property color tone: state_ === "wrong" ? red : Theme.accent

    Component.onCompleted: { arrive.start(); Sfx.play("window-question") }
    NumberAnimation { id: arrive; target: win; property: "enter"; from: 0; to: 1; duration: 620; easing.type: Easing.OutCubic }
    NumberAnimation { id: away; target: win; property: "enter"; to: 0; duration: 200; easing.type: Easing.InCubic; onFinished: win.finished() }
    NumberAnimation { id: opening; target: win; property: "burst"; from: 0; to: 1; duration: 700; easing.type: Easing.OutCubic; onFinished: away.start() }
    NumberAnimation { id: shake; target: win; property: "glitch"; from: 1; to: 0; duration: 520; easing.type: Easing.OutCubic }
    Behavior on spin { NumberAnimation { duration: 400 } }

    function send() {
        if (state_ !== "ask" || !flow?.isResponseRequired) return
        state_ = "check"; spin = 1
        flow.submit(field.text)
    }
    function cancel() {
        if (state_ === "open" || state_ === "gone") return
        state_ = "gone"; field.text = ""
        flow?.cancelAuthenticationRequest()
        Sfx.play("layer-close"); away.start()
    }
    Connections {
        target: win.flow; ignoreUnknownSignals: true
        function onAuthenticationSucceeded() { win.state_ = "open"; win.spin = 0; field.text = ""; Sfx.play("unlock"); opening.start() }
        function onAuthenticationFailed() { win.wrong() }
        function onFailedChanged() { if (win.flow.failed) win.wrong() }
        function onAuthenticationRequestCancelled() { if (win.state_ !== "gone") { win.state_ = "gone"; away.start() } }
        function onIsResponseRequiredChanged() { if (win.flow.isResponseRequired && win.state_ === "wrong") retry.restart() }
        function onIsCompletedChanged() { if (win.flow.isCompleted && !win.flow.isSuccessful && win.state_ === "check") win.wrong() }
    }
    function wrong() {
        if (state_ === "wrong" || state_ === "open" || state_ === "gone") return
        state_ = "wrong"; spin = 0; field.text = ""; Sfx.play("dialog-error"); shake.start(); retry.restart()
    }
    Timer { id: retry; interval: 1300; onTriggered: if (win.state_ === "wrong") win.state_ = "ask" }

    Item {
        id: back
        anchors.fill: parent
        opacity: Math.min(1, win.enter * 1.4)
        Keys.onEscapePressed: win.cancel()
        // the room goes dark; a faint grid and a glow behind the iris, drawn once
        Rectangle { anchors.fill: parent; color: Qt.rgba(Theme.bg.r * .16, Theme.bg.g * .16, Theme.bg.b * .2, .95) }
        Canvas {
            anchors.fill: parent; renderStrategy: Canvas.Immediate
            onPaint: { const c = getContext("2d"); c.clearRect(0, 0, width, height); c.fillStyle = Qt.rgba(Theme.dim.r, Theme.dim.g, Theme.dim.b, .09)
                for (let x = 24; x < width; x += 32) for (let y = 24; y < height; y += 32) c.fillRect(x, y, 1.5, 1.5) }
        }
        Shape {
            anchors.fill: parent
            ShapePath { strokeWidth: -1
                fillGradient: RadialGradient { centerX: back.width / 2; centerY: back.height * .43; centerRadius: back.height * .55; focalX: centerX; focalY: centerY
                    GradientStop { position: 0; color: Qt.rgba(win.tone.r, win.tone.g, win.tone.b, .13) }
                    GradientStop { position: 1; color: "transparent" } }
                PathRectangle { width: back.width; height: back.height } }
        }
        MouseArea { anchors.fill: parent }     // clicks outside do nothing: only Esc cancels

        Item {
            id: stage
            width: 1280; height: 720; anchors.centerIn: parent; scale: Math.min(parent.width / 1280, parent.height / 720)
            readonly property real cx: 640
            readonly property real cy: 290
            transform: Translate { x: win.glitch * 14 * Math.sin(win.glitch * 40) }

            // corner brackets of the scan area, sliding out from the middle
            Repeater {
                model: 4
                Shape {
                    id: br
                    required property int index
                    readonly property real sx: index % 2 ? 1 : -1
                    readonly property real sy: index > 1 ? 1 : -1
                    x: stage.cx + sx * (120 + 250 * win.enter); y: stage.cy + 40 + sy * (90 + 190 * win.enter)
                    opacity: .55 * win.enter
                    ShapePath { strokeColor: win.tone; strokeWidth: 2; fillColor: "transparent"; capStyle: ShapePath.FlatCap
                        startX: 0; startY: -28 * br.sy
                        PathLine { x: 0; y: 0 } PathLine { x: -28 * br.sx; y: 0 } }
                }
            }

            // header, typed out
            Item {
                x: 0; width: 1280; y: 28
                readonly property string head: win.state_ === "open" ? "ACCESS  GRANTED" : win.state_ === "wrong" ? "ACCESS  DENIED" : "AUTHORIZATION  REQUIRED"
                readonly property string shown: head.slice(0, Math.round(head.length * Math.min(1, win.enter * 1.3)))
                Label { anchors.horizontalCenter: parent.horizontalCenter; x: 3 * win.glitch; text: parent.shown; color: win.cyan; opacity: .7 * win.glitch; font { pixelSize: 22; letterSpacing: 7 } renderType: Text.QtRendering }
                Label { anchors.horizontalCenter: parent.horizontalCenter; x: -3 * win.glitch; text: parent.shown; color: win.red; opacity: .7 * win.glitch; font { pixelSize: 22; letterSpacing: 7 } renderType: Text.QtRendering }
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: parent.shown; color: win.tone; font { pixelSize: 22; letterSpacing: 7; bold: true } renderType: Text.QtRendering }
            }

            // the iris
            Item {
                id: iris
                x: stage.cx; y: stage.cy
                scale: (.86 + .14 * win.enter) * (1 + .5 * win.burst)
                opacity: 1 - win.burst

                Rectangle { x: -104; y: -104; width: 208; height: 208; radius: 104; antialiasing: true
                    color: Qt.rgba(Theme.bg.r * .3, Theme.bg.g * .3, Theme.bg.b * .34, 1); border { width: 1.5; color: Qt.rgba(win.tone.r, win.tone.g, win.tone.b, .35) } }

                // 60 ticks; every character lights the next five
                Item {
                    id: ticks
                    RotationAnimation on rotation { from: 0; to: 360; duration: 90000; loops: Animation.Infinite; running: win.visible }
                    Repeater {
                        model: 60
                        Rectangle {
                            required property int index
                            readonly property bool lit: win.state_ === "open" || index < win.typed * 5
                            width: 3; height: index % 5 ? 10 : 18; radius: 1.5; antialiasing: true
                            x: -width / 2; y: -170
                            transform: Rotation { origin.x: 1.5; origin.y: 170; angle: index * 6 }
                            color: lit ? win.tone : Theme.faint
                            opacity: lit ? 1 : .55
                            Behavior on color { ColorAnimation { duration: 140 } }
                        }
                    }
                }
                // three arcs turning the other way, fast while the password is checked
                Shape {
                    id: arcs
                    property real turn: 0
                    width: 0; height: 0; transformOrigin: Item.TopLeft; rotation: turn
                    preferredRendererType: Shape.CurveRenderer
                    FrameAnimation { running: win.visible; onTriggered: arcs.turn = (arcs.turn - frameTime * (14 + 520 * win.spin)) % 360 }
                    component Arc: ShapePath {
                        property real at
                        strokeColor: win.tone; strokeWidth: 2.5; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                        PathAngleArc { centerX: 0; centerY: 0; radiusX: 138; radiusY: 138; startAngle: at; sweepAngle: 64 }
                    }
                    Arc { at: 0 } Arc { at: 120 } Arc { at: 240 }
                }
                // the scanning line inside
                Shape {
                    id: sweep
                    property real turn: 0
                    width: 0; height: 0; transformOrigin: Item.TopLeft; rotation: turn; opacity: .35 + .65 * win.spin
                    preferredRendererType: Shape.CurveRenderer
                    FrameAnimation { running: win.visible; onTriggered: sweep.turn = (sweep.turn + frameTime * (60 + 300 * win.spin)) % 360 }
                    ShapePath { strokeColor: win.cyan; strokeWidth: 1.5; fillColor: "transparent"
                        PathAngleArc { centerX: 0; centerY: 0; radiusX: 118; radiusY: 118; startAngle: 0; sweepAngle: 30 } }
                }
                // the lock: its shackle rises when the gate opens
                Glyph {
                    x: -26; y: -30; size: 52; pen: 1.6; color: win.tone
                    path: win.state_ === "open" ? "M7 11h10a2 2 0 0 1 2 2v5a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2v-5a2 2 0 0 1 2-2zM8 11V7a4 4 0 0 1 7.6-1.8" : ""
                    name: win.state_ === "open" ? "" : "lock"
                }
                Label { x: -60; width: 120; y: 30; horizontalAlignment: Text.AlignHCenter; font { pixelSize: 12; letterSpacing: 3 } color: Theme.dim; renderType: Text.QtRendering
                    text: win.state_ === "check" ? "VERIFYING" : win.state_ === "open" ? "OPEN" : win.typed ? win.typed + (win.typed === 1 ? " CHAR" : " CHARS") : "LOCKED" }
            }
            Glow { width: 520 * win.burst + 1; height: width; x: stage.cx - width / 2; y: stage.cy - height / 2; tint: Qt.lighter(Theme.accent, 1.3); core: 90; haze: 6
                opacity: Math.sin(win.burst * Math.PI); visible: win.burst > 0 && win.burst < 1 }

            // what asks, and as whom
            Column {
                x: 340; width: 600; y: 492; spacing: 8
                Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight
                    text: win.flow?.message ?? ""; font.pixelSize: 17; renderType: Text.QtRendering }
                Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; color: Theme.faint; font { pixelSize: 12; letterSpacing: 1 } renderType: Text.QtRendering
                    text: (win.flow?.actionId ?? "") + "   ·   your password (" + win.user + ")" }
            }

            // the password: one diamond per character, never the characters themselves
            Item {
                x: 340; width: 600; y: 580; height: 40
                Row {
                    anchors.centerIn: parent; spacing: 10
                    visible: !(win.flow?.responseVisible ?? false)
                    Repeater {
                        model: Math.min(win.typed, 28)
                        Rectangle {
                            width: 10; height: 10; rotation: 45; antialiasing: true; color: win.tone
                            scale: 0; Component.onCompleted: pop.start()
                            NumberAnimation on scale { id: pop; running: false; to: 1; duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring }
                        }
                    }
                    Rectangle { width: 2; height: 22; color: win.tone; anchors.verticalCenter: parent.verticalCenter; visible: win.state_ === "ask"
                        SequentialAnimation on opacity { loops: Animation.Infinite; running: win.state_ === "ask"; NumberAnimation { to: 0; duration: 500 } NumberAnimation { to: 1; duration: 500 } } }
                }
                Label { anchors.centerIn: parent; visible: win.flow?.responseVisible ?? false; text: field.text; color: win.tone; font.pixelSize: 18 }
                Label { anchors.centerIn: parent; visible: !win.typed && win.state_ === "ask"; anchors.horizontalCenterOffset: 70; color: Theme.dim; font.pixelSize: 14; renderType: Text.QtRendering
                    text: (win.flow?.inputPrompt ?? "Password").replace(/:\s*$/, "") }
                TextInput {
                    id: field
                    width: 1; height: 1; opacity: 0; focus: true
                    echoMode: TextInput.NoEcho; inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhHiddenText
                    readOnly: win.state_ !== "ask"
                    Component.onCompleted: forceActiveFocus()
                    onAccepted: win.send()
                    Keys.onEscapePressed: win.cancel()
                }
            }
            Label { x: 340; width: 600; y: 628; horizontalAlignment: Text.AlignHCenter; color: win.state_ === "wrong" ? win.red : Theme.dim; font.pixelSize: 14; renderType: Text.QtRendering
                text: win.state_ === "wrong" ? (win.flow?.supplementaryMessage || "Wrong password. Try again.") : win.flow?.supplementaryMessage ?? "" }
            Label { x: 340; width: 600; y: 676; horizontalAlignment: Text.AlignHCenter; color: Theme.faint; font { pixelSize: 12; letterSpacing: 2 } renderType: Text.QtRendering
                text: "ENTER  confirm      ESC  cancel" }
        }
    }
}
