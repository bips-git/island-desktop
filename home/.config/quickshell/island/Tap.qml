import QtQuick

// Icon and/or text that can be pressed
Item {
    id: t
    property string glyph; property string text; property string tail; property string pic
    property bool big: false; property bool hot: false; property bool faint: false; property bool mark: false
    property real pad: 8
    signal tapped()
    signal scrolled(bool up)
    implicitWidth: r.implicitWidth + pad * 2; implicitHeight: 40
    Rectangle { anchors.centerIn: parent; width: parent.width; height: 30; radius: 15; color: Theme.raised; opacity: m.containsMouse ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 120 } } }
    Grid {
        id: r
        rows: 1; columnSpacing: 7; verticalItemAlignment: Grid.AlignVCenter; anchors.centerIn: parent
        scale: m.pressed ? .86 : 1
        Behavior on scale { NumberAnimation { duration: 280; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
        Image { visible: t.pic !== "" && status === Image.Ready; width: 22; height: 22; source: t.pic; sourceSize: Qt.size(44, 44); fillMode: Image.PreserveAspectCrop; asynchronous: true }
        Glyph { visible: t.glyph !== ""; name: t.glyph || "app"; color: t.faint ? Theme.faint : Theme.fg }
        Label { visible: t.text !== ""; width: Math.min(implicitWidth, 150); text: t.text; font.pixelSize: t.big ? 18 : 15; font.bold: t.big; color: t.hot ? Theme.warn : Theme.fg }
        Glyph { visible: t.tail !== ""; name: t.tail || "app"; size: 14; color: Theme.accent }
    }
    Rectangle { width: 7; height: 7; radius: 4; color: Theme.accent; anchors { right: parent.right; rightMargin: 1; top: parent.top; topMargin: 9 }
        scale: t.mark ? 1 : 0; Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } } }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Sfx.play("tap"); t.tapped() } onWheel: w => t.scrolled(w.angleDelta.y > 0) }
}
