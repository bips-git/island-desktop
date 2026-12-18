import QtQuick

// One clickable line: icon, name, detail, and a switch if it has an on/off state
Rectangle {
    id: r
    property string glyph
    property string icon
    property string text
    property string detail
    property bool on: false
    property bool selected: false
    property bool toggle: false
    signal clicked()
    signal toggled()
    width: parent?.width ?? 0; height: 40; radius: 14
    color: selected || m.containsMouse || activeFocus ? Theme.raised : "transparent"
    activeFocusOnTab: true
    Keys.onReturnPressed: clicked()
    Keys.onSpacePressed: toggle ? toggled() : clicked()
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Sfx.play(r.toggle ? "toggle" : "tap"); r.clicked() } }
    Item {
        id: pic
        x: 12; width: 22; height: 22; anchors.verticalCenter: parent.verticalCenter
        scale: m.pressed ? .82 : 1
        Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
        Image { id: im; anchors.fill: parent; source: r.icon; visible: status === Image.Ready; sourceSize: Qt.size(44, 44); asynchronous: true }
        Glyph { anchors.centerIn: parent; visible: !im.visible; name: r.glyph; color: r.on ? Theme.accent : Theme.fg }
    }
    Label { anchors { left: pic.right; leftMargin: 12; right: det.left; rightMargin: 10; verticalCenter: parent.verticalCenter } text: r.text }
    Label { id: det; anchors { right: sw.visible ? sw.left : parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, r.width * .5); text: r.detail; color: r.on ? Theme.accent : Theme.dim; font.pixelSize: 14 }
    Switch { id: sw; visible: r.toggle; checked: r.on; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } onToggled: r.toggled() }
}
