import QtQuick

// Eclipse. A planet slides in front of the light; every letter lights a bead on its rim.
// The light is drawn once into a picture (corona.frag), so every frame only moves and fades a few finished layers.
Item {
    id: e
    property var f: null
    readonly property int inMs: 1250
    readonly property int outMs: 950
    readonly property var sounds: ({ shut: "lock", open: "unlock", key: "cave-gem-#" })
    readonly property alias ready: views.ready
    readonly property real h: height
    readonly property real rim: h * .285
    readonly property real cx: width / 2
    readonly property real cy: h * .45
    readonly property real s: 1 - (f?.shut ?? 1)
    readonly property real o: f?.out ?? 0
    readonly property real dx: (1.15 * s * s - 1.5 * o * o) * h
    readonly property real dy: (-.62 * s * s + .55 * o * o) * h
    function soft(a, b, x) { const t = Math.max(0, Math.min(1, (x - a) / (b - a))); return t * t * (3 - 2 * t) }
    readonly property real cover: soft(2 * rim, 0, Math.hypot(dx, dy))
    readonly property color warm: Qt.rgba(Theme.accent.r * .65 + .35, Theme.accent.g * .65 + .35, Theme.accent.b * .65 + .35, 1)
    readonly property color hot: "#ff6a4a"

    Views { id: views; anchors.fill: parent; f: e.f; wall: e.o > 0 ? 1 - e.soft(.2, .6, e.o) : e.soft(.5, .9, e.cover) }
    Rectangle { anchors.fill: parent; color: Qt.rgba(Theme.bg.r * .22, Theme.bg.g * .2, Theme.bg.b * .22, 1); opacity: .84 * e.cover }

    component Light: Item {
        id: li
        property color tint
        property real strength
        anchors.fill: parent
        ShaderEffect { id: gen; anchors.fill: parent; visible: false; blending: false; fragmentShader: "corona.frag.qsb"
            property color tint: li.tint
            property real aspect: width / Math.max(1, height)
            property real rim: .285
            property real cy: .45
            onAspectChanged: once.scheduleUpdate()
            onTintChanged: once.scheduleUpdate() }
        // a trace of it is always drawn, so nothing has to be prepared in the middle of a movement
        ShaderEffectSource { id: once; anchors.fill: parent; sourceItem: gen; live: false; smooth: true; opacity: Math.max(.004, Math.min(1, li.strength)) }
    }
    Light { tint: e.warm; strength: e.cover * (.74 + .26 * (e.f?.kick ?? 0)) * (1 - .85 * (e.f?.wrong ?? 0)) }
    Light { tint: e.hot; strength: e.cover * (e.f?.wrong ?? 0) * .95 }

    // the light itself, before and after
    Item {
        id: sun
        readonly property real grown: e.soft(.02, .3, 1 - e.s)
        opacity: (1 - e.soft(.55, 1, e.cover)) * (1 - e.soft(.28, .66, e.o)); visible: opacity > 0 && grown > 0
        Glow { x: e.cx - width / 2; y: e.cy - height / 2; width: e.rim * 5.2 * sun.grown; height: width; core: 9; haze: 2.6 }
        Rectangle { x: e.cx - width / 2; y: e.cy - height / 2; width: e.rim * 1.94 * sun.grown; height: width; radius: width / 2; color: "#fff8ec" }
    }

    Item {                                   // the planet, with everything that is on it
        x: e.cx + e.dx; y: e.cy + e.dy; visible: e.o < 1 && (e.s < 1 || !e.f?.desk)
        Rectangle { x: -e.rim; y: -e.rim; width: e.rim * 2; height: width; radius: e.rim; color: Qt.rgba(Theme.bg.r * .2, Theme.bg.g * .2, Theme.bg.b * .24, 1) }
        Item {
            opacity: e.soft(.35, .95, e.cover); visible: opacity > 0
            Num { id: t; text: e.f?.time ?? ""; size: e.h * .135; pen: 2.6; x: -width / 2; y: -height / 2 - e.h * .02 }
            Label { text: e.f?.day ?? ""; font.pixelSize: e.h * .0225; color: Theme.dim; x: -width / 2; y: e.h * .083; renderType: Text.QtRendering }
            Label { text: e.f?.message ?? ""; font.pixelSize: e.h * .021; color: e.f?.tone ?? Theme.dim; width: e.rim * 1.5; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; maximumLineCount: 2; x: -width / 2; y: e.h * .125; renderType: Text.QtRendering }
        }
        Repeater {
            model: 24
            Glow {
                required property int index
                readonly property real on: Math.max(0, Math.min(1, (e.f?.letters ?? 0) - index))
                readonly property real angle: (index * 15 - 90) * Math.PI / 180
                readonly property bool last: index === (e.f?.shown ?? 0) - 1
                width: e.h * .17 * (1 + (last ? .9 * (e.f?.kick ?? 0) : 0)); height: width
                x: Math.cos(angle) * e.rim - width / 2; y: Math.sin(angle) * e.rim - height / 2
                opacity: on * e.cover; visible: opacity > 0
                tint: (e.f?.wrong ?? 0) > .3 ? e.hot : "#fff1dc"; core: 130; haze: 9
            }
        }
    }
    Glow {                                   // one flash where the light breaks out again
        readonly property real on: e.soft(0, .16, e.o) * (1 - e.soft(.2, .6, e.o))
        x: e.cx + e.rim * .82 - width / 2; y: e.cy - e.rim * .57 - height / 2; width: e.h * 1.5; height: width
        core: 60; haze: 5; opacity: Math.max(.004, on)
    }
}
