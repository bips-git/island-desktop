import QtQuick
// Round on/off button with its name under it. Right click opens its list.
Item {
    id: q
    required property var sh
    property var item                     // { k, glyph, text, on }
    property real size: 42
    property bool named: true
    width: size; height: size
    Rectangle {
        id: face
        anchors.fill: parent; radius: width / 2; color: q.item.on ? Theme.accent : p.containsMouse ? Theme.faint : Theme.raised
        Behavior on color { ColorAnimation { duration: 160 } }
        scale: p.pressed ? .88 : 1; Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
        Glyph { anchors.centerIn: parent; name: q.item.glyph; size: q.size * .46; color: q.item.on ? Theme.ink : Theme.fg }
    }
    Label { visible: q.named; anchors { horizontalCenter: parent.horizontalCenter; top: parent.bottom; topMargin: 4 } width: Math.min(implicitWidth, q.size + 34); text: q.item.text; font.pixelSize: 13; color: Theme.dim }
    Press { id: p; anchors.fill: parent; silent: true; onTapped: { Sfx.play(q.item.on ? "key-off" : "key-on"); q.sh.flip(q.item.k) } onMenu: q.sh.menuAt(q.item.k, q) }
}
