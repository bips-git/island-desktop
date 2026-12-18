import QtQuick
Rectangle {
    id: s
    property bool checked
    signal toggled()
    width: 44; height: 24; radius: 12
    color: checked ? Theme.accent : Theme.faint
    Behavior on color { ColorAnimation { duration: 160 } }
    Rectangle {
        readonly property real grown: m.pressed ? 22 : 18
        width: grown; height: 18; radius: 9; y: 3; x: s.checked ? s.width - width - 3 : 3
        color: s.checked ? Theme.ink : Theme.fg
        Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
        Behavior on width { NumberAnimation { duration: 120 } }
    }
    MouseArea { id: m; anchors.fill: parent; anchors.margins: -8; cursorShape: Qt.PointingHandCursor; onClicked: { Sfx.play(s.checked ? "key-off" : "key-on"); s.toggled() } }
}
