import QtQuick
// One network or device: picture, name, state. Click acts, right click shows more; `more` is what unfolds below.
Item {
    id: r
    property string glyph
    property real strength: -1            // 0-1 draws Wi-Fi arcs instead of the glyph
    property string text
    property string detail
    property bool on: false
    property bool locked: false
    property bool unfolded: false
    property bool problem: false
    property Component more
    signal tapped()
    signal menu()
    implicitHeight: 44 + (fold.active ? fold.height : 0)
    Rectangle { anchors.fill: parent; radius: 14; color: Theme.raised; opacity: p.containsMouse || r.unfolded ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 100 } } }
    Item {
        x: 12; y: 12; width: 20; height: 20
        readonly property color tint: r.on ? Theme.accent : Theme.fg
        Glyph { visible: r.strength < 0; size: 20; name: r.glyph || "app"; color: parent.tint }
        Repeater {
            model: r.strength < 0 ? 0 : ["M12 19.5v.1", "M9 16a5 5 0 0 1 6 0", "M5.5 12.5a10 10 0 0 1 13 0", "M2 9a15 15 0 0 1 20 0"]
            Glyph { required property string modelData; required property int index; size: 20; path: modelData; pen: index ? 2.1 : 3; color: r.strength > [-1, .25, .5, .75][index] ? parent.tint : Theme.faint }
        }
    }
    Column {
        anchors { left: parent.left; leftMargin: 44; right: parent.right; rightMargin: r.locked ? 36 : 12 }
        y: 22 - height / 2
        Label { width: parent.width; text: r.text; font.bold: r.on }
        Label { width: parent.width; visible: text !== ""; text: r.detail; font.pixelSize: 13; color: r.problem ? Theme.warn : r.on ? Theme.accent : Theme.dim }
    }
    Glyph { visible: r.locked; x: parent.width - 28; y: 14; size: 15; name: "lock"; color: Theme.dim }
    Press { id: p; width: parent.width; height: 44; onTapped: r.tapped(); onMenu: r.menu() }
    Loader { id: fold; y: 44; width: parent.width; active: r.unfolded && r.more !== null; sourceComponent: r.more }
}
