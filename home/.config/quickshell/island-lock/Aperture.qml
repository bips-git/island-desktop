import QtQuick

// Aperture. A camera shutter closes over the desktop until one window is left. Letters open it a notch,
// a wrong password snaps it, the right one swings it open. The blades are one small shader (blades.frag).
Item {
    id: a
    property var f: null
    readonly property int inMs: 800
    readonly property int outMs: 700
    readonly property var sounds: ({ shut: "camera-shutter", open: "unlock", key: "press-down" })
    readonly property alias ready: views.ready
    readonly property real h: height
    readonly property real aspect: width / Math.max(1, height)
    readonly property real far: Math.hypot(aspect / 2, .57) + .04          // wide open: past the corners
    readonly property real shut: f?.shut ?? 1
    readonly property real o: f?.out ?? 0
    readonly property real notch: .245 + (f?.letters ?? 0) * .0055 + (f?.kick ?? 0) * .014 - .09 * (f?.wrong ?? 0)
    readonly property real gap: { const g = far + (notch - far) * shut; return g + (far - g) * o }
    readonly property real calm: Math.max(0, shut * 4 - 3) * Math.max(0, 1 - o * 5)

    Views {
        id: views
        width: parent.width; height: parent.height; f: a.f; wall: a.o > 0 ? 1 - Math.min(1, a.o * 2) : Math.max(0, Math.min(1, a.shut * 3 - 2))
        // the picture behind the opening moves a little against it
        readonly property real lean: a.shut * (1 - a.o)
        x: -(a.f?.mx ?? 0) * 9 * lean; y: -(a.f?.my ?? 0) * 7 * lean; scale: 1 + .03 * lean
    }
    Rectangle { anchors.fill: parent; color: "#080a12"; opacity: .34 * Math.max(0, a.shut * 1.4 - .4) * (1 - a.o); visible: opacity > 0 }
    ShaderEffect {
        id: blades
        anchors.fill: parent; fragmentShader: "blades.frag.qsb"; visible: a.o < 1
        property color metal: Theme.bg
        property color edge: Qt.tint(Theme.accent, Qt.alpha(Theme.warn, a.f?.wrong ?? 0))
        property real aspect: a.aspect
        property real cy: .43
        property real gap: parent.gap
        property real twist: -.9 * parent.gap / parent.far + .35 + (parent.f?.kick ?? 0) * .05
        property real light: -2.2 + (parent.f?.mx ?? 0) * .5
        property real dot_: 1 / Math.max(1, parent.h * Screen.devicePixelRatio)
    }
    Item {
        anchors.fill: parent; opacity: a.calm; visible: opacity > 0
        Item {
            x: parent.width / 2 - (a.f?.mx ?? 0) * 5; y: a.h * .43 - (a.f?.my ?? 0) * 5
            Num { text: a.f?.time ?? ""; size: a.h * .118; pen: 6.4; color: Qt.rgba(0, 0, 0, .34); x: -width / 2; y: -height / 2 }       // a dark rim keeps it readable over clouds
            Num { text: a.f?.time ?? ""; size: a.h * .118; pen: 3.2; x: -width / 2; y: -height / 2 }
        }
        Repeater {                           // one mark per letter, under the opening
            model: 24
            Item {
                required property int index
                readonly property real on: Math.max(0, Math.min(1, (a.f?.letters ?? 0) - index))
                x: a.width / 2; y: a.h * .43; rotation: -(index - ((a.f?.letters ?? 0) - 1) / 2) * 3.4; visible: on > 0
                Rectangle { width: a.h * .0055; height: a.h * .022 * parent.on; radius: width / 2; x: -width / 2; y: a.h * (a.gap * 1.0642 + .016); color: blades.edge }
            }
        }
        Label { text: a.f?.day ?? ""; font.pixelSize: a.h * .0245; color: Theme.dim; x: (a.width - width) / 2; y: a.h * .868; renderType: Text.QtRendering }
        Label { text: a.f?.message ?? ""; font.pixelSize: a.h * .0235; color: a.f?.tone ?? Theme.dim; x: (a.width - width) / 2; y: a.h * .91; renderType: Text.QtRendering }
    }
}
