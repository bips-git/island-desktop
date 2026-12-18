import QtQuick
import Quickshell.Services.UPower
// Saver, balanced, fast
Rectangle {
    id: seg
    readonly property var modes: [[PowerProfile.PowerSaver, "Saver"], [PowerProfile.Balanced, "Balanced"], [PowerProfile.Performance, "Fast"]]
    readonly property int at: modes.findIndex(m => m[0] === PowerProfiles.profile)
    height: 32; radius: 16; color: Theme.raised
    Rectangle { width: parent.width / 3; height: parent.height; radius: 16; color: Theme.accent; visible: seg.at >= 0; x: Math.max(0, seg.at) * width
        Behavior on x { NumberAnimation { duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.settle } } }
    Repeater {
        model: seg.modes
        Item {
            required property var modelData
            required property int index
            width: seg.width / 3; height: seg.height; x: index * width
            Label { anchors.centerIn: parent; font.pixelSize: 14; text: parent.modelData[1]; font.bold: seg.at === parent.index; color: seg.at === parent.index ? Theme.ink : Theme.fg }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: PowerProfiles.profile = parent.modelData[0] }
        }
    }
}
