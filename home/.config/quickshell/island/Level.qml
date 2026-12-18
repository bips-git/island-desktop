import QtQuick

// Thick slider with its icon inside: drag, click or scroll. Also the whole island while a level changes.
Rectangle {
    id: s
    property string glyph
    property real value: 0
    property string word          // shown instead of the number
    signal moved(real v)
    signal glyphClicked()
    readonly property real shown: Math.max(0, Math.min(1, value))
    width: parent?.width ?? 0; height: 34; radius: 14; color: Theme.raised
    Rectangle {
        id: fill
        width: Math.max(34, s.width * s.shown); height: parent.height; radius: s.radius; color: Theme.accent
        Behavior on width { enabled: !m.pressed; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
    }
    Glyph { id: i; x: 9; anchors.verticalCenter: parent.verticalCenter; name: s.glyph; size: 17; color: Theme.ink }
    Label { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: s.word || Math.round(s.value * 100) + "%"; font.bold: true; color: fill.width > s.width - 34 ? Theme.ink : Theme.fg }
    MouseArea {
        id: m
        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
        property bool onGlyph: false
        function at(x) { s.moved(Math.max(0, Math.min(1, x / s.width))) }
        onPressed: e => { onGlyph = e.x < 32; if (!onGlyph) at(e.x) }
        onPositionChanged: e => { if (Math.abs(e.x - 16) > 22) onGlyph = false; if (!onGlyph) at(e.x) }
        onClicked: if (onGlyph) s.glyphClicked()
        onWheel: w => s.moved(Math.max(0, Math.min(1, s.value + (w.angleDelta.y > 0 ? .05 : -.05))))
    }
}
