import QtQuick

// One month, Monday first. Scroll or use the arrows; click the name to come back to today.
Item {
    id: m
    property date today
    property int shift: 0
    readonly property date first: new Date(today.getFullYear(), today.getMonth() + shift, 1)
    readonly property int lead: (first.getDay() + 6) % 7
    readonly property int days: new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()
    readonly property real cell: width / 7
    implicitHeight: 66 + Math.ceil((lead + days) / 7) * 28
    Label { x: 12; height: 40; verticalAlignment: Text.AlignVCenter; font.pixelSize: 17; font.bold: true; text: m.shift ? Qt.formatDate(m.first, "MMMM yyyy") : Qt.formatDate(m.today, "dddd d MMMM")
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: m.shift = 0 } }
    Tap { anchors.right: nx.left; glyph: "back"; onTapped: m.shift-- }
    Tap { id: nx; anchors.right: parent.right; glyph: "next"; onTapped: m.shift++ }
    Repeater { model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
        Label { required property int index; required property string modelData; x: index * m.cell; y: 40; width: m.cell; horizontalAlignment: Text.AlignHCenter; color: Theme.dim; font.pixelSize: 13; text: modelData } }
    Repeater { model: m.days
        Item {
            id: d
            required property int index
            readonly property int slot: index + m.lead
            readonly property bool now: !m.shift && index + 1 === m.today.getDate()
            x: slot % 7 * m.cell; y: 62 + Math.floor(slot / 7) * 28; width: m.cell; height: 28
            Rectangle { anchors.centerIn: parent; width: 32; height: 24; radius: 12; visible: d.now; color: Theme.accent }
            Label { anchors.centerIn: parent; text: d.index + 1; font.bold: d.now; color: d.now ? Theme.ink : d.slot % 7 > 4 ? Theme.dim : Theme.fg }
        } }
    WheelHandler { onWheel: e => m.shift += e.angleDelta.y > 0 ? -1 : 1 }
}
