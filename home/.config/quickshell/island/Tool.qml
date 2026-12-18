import QtQuick
// Icon above a short word
Item {
    id: t
    property string glyph; property string text; property bool hot: false
    signal tapped()
    height: 58
    Rectangle { anchors.fill: parent; radius: 16; color: m.containsMouse ? Theme.raised : "transparent" }
    Glyph { anchors.horizontalCenter: parent.horizontalCenter; y: 10; size: 20; name: t.glyph; color: t.hot ? Theme.warn : Theme.fg
        scale: m.pressed ? .82 : 1; Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } } }
    Label { anchors.horizontalCenter: parent.horizontalCenter; y: 36; font.pixelSize: 13; color: t.hot ? Theme.warn : Theme.dim; text: t.text }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Sfx.play("tap"); t.tapped() } }
}
