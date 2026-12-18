import QtQuick
import Quickshell.Widgets
import Qt.labs.folderlistmodel

// Wallpaper picker: everything in ~/Pictures/Wallpapers. The colours follow the picture.
Item {
    id: w
    required property var sh
    implicitHeight: 200
    focus: true
    Entry { glyph: "back"; text: "Wallpaper"; activeFocusOnTab: false; onClicked: w.sh.open = "settings" }
    FolderListModel { id: files; folder: "file://" + Theme.pictures; showDirs: false; nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp"]
        onStatusChanged: if (status === FolderListModel.Ready) list.currentIndex = Math.max(0, indexOf("file://" + Theme.wallpaper)) }
    function use(i) { Theme.saved.wallpaper = files.get(i, "filePath") }
    Keys.onLeftPressed: list.decrementCurrentIndex()
    Keys.onRightPressed: list.incrementCurrentIndex()
    Keys.onReturnPressed: use(list.currentIndex)
    ListView {
        id: list
        y: 48; width: parent.width; height: 116; orientation: ListView.Horizontal; spacing: 10; clip: true; model: files; boundsBehavior: Flickable.StopAtBounds
        delegate: Rectangle {
            id: th
            required property string filePath
            required property int index
            readonly property bool used: filePath === Theme.wallpaper
            width: 196; height: 116; radius: 16
            color: used ? Theme.accent : ListView.isCurrentItem || m.containsMouse ? Theme.faint : "transparent"
            scale: m.pressed ? .95 : 1
            Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
            ClippingRectangle { anchors { fill: parent; margins: 4 } radius: 12; color: Theme.raised; Image { anchors.fill: parent; source: "file://" + th.filePath; fillMode: Image.PreserveAspectCrop; sourceSize.width: 400; asynchronous: true } }
            MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { list.currentIndex = th.index; w.use(th.index) } }
        }
    }
    Label { x: 12; y: 172; color: Theme.dim; font.pixelSize: 14; text: files.count ? "Add pictures to ~/Pictures/Wallpapers" : "No pictures yet. Put some in ~/Pictures/Wallpapers" }
}
