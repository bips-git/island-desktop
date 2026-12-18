import QtQuick
import Quickshell

// One notification. Click = open it, right click = dismiss.
Rectangle {
    id: r
    property var note
    property string time
    property int lines: 4
    signal done()
    readonly property var extra: (note?.actions ?? []).filter(a => a.identifier !== "default" && a.text)
    readonly property string image: note?.image || ((note?.appIcon ?? "").startsWith("/") ? "file://" + note.appIcon : Quickshell.iconPath(note?.appIcon || "", true))
    readonly property bool shot: image.includes("/Screenshots/")
    implicitHeight: Math.max(col.height, im.visible ? im.height : 0) + 22; radius: 14
    color: m.containsMouse ? Theme.raised : "transparent"
    MouseArea {
        id: m
        anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: e => {
            if (e.button === Qt.LeftButton) { const a = r.note?.actions.find(x => x.identifier === "default"); if (a) a.invoke() }
            r.done()
        }
    }
    Image { id: im; x: 12; y: 12; width: r.shot ? 96 : 32; height: r.shot ? 54 : 32; visible: status === Image.Ready; source: r.image; sourceSize.width: r.shot ? 192 : 64; asynchronous: true; fillMode: Image.PreserveAspectCrop }
    Column {
        id: col
        x: im.visible ? im.width + 24 : 12; y: 10; width: parent.width - x - 12; spacing: 2
        Item { width: parent.width; height: 20
            Label { width: parent.width - tm.width - 8; font.bold: true; text: r.note?.summary || r.note?.appName || "" }
            Label { id: tm; anchors.right: parent.right; color: Theme.dim; font.pixelSize: 14; text: r.time } }
        Label { width: parent.width; visible: text !== ""; color: Theme.dim; wrapMode: Text.Wrap; maximumLineCount: r.lines; text: (r.note?.body ?? "").replace(/<[^>]*>/g, "") }
        Flow { width: parent.width; spacing: 6; topPadding: 6; visible: r.extra.length > 0
            Repeater { model: r.extra
                Rectangle { required property var modelData; width: al.implicitWidth + 24; height: 28; radius: 14; color: Theme.accent
                    Label { id: al; anchors.centerIn: parent; text: parent.modelData.text; color: Theme.ink; font.pixelSize: 14 }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { parent.modelData.invoke(); r.done() } } } } }
    }
}
