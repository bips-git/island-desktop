import QtQuick
import Quickshell

// Date and notification history
Item {
    id: n
    required property var sh
    implicitHeight: month.height + 8 + list.height + (list.count ? 42 : 0)
    Month { id: month; width: parent.width; today: n.sh.date }
    ListView {
        id: list
        y: month.height + 8; width: parent.width; height: Math.max(40, Math.min(470 - month.height - 50, contentHeight)); clip: true; spacing: 4
        model: n.sh.notes; boundsBehavior: Flickable.StopAtBounds
        Label { visible: list.count === 0; x: 12; y: 8; color: Theme.dim; text: "No notifications. " }
        delegate: Note { required property var modelData; note: modelData; time: n.sh.times[modelData.id] ?? ""; width: list.width; onDone: modelData.dismiss() }
    }
    Entry { anchors.bottom: parent.bottom; visible: list.count > 0; glyph: "check"; text: "Clear all"; onClicked: n.sh.clearNotes() }
}
