import QtQuick
// Your desktop as it was, and the wallpaper over it. Both are plain pictures.
Item {
    id: v
    property var f: null
    property real wall: 1                   // how much of the wallpaper covers the desktop picture
    readonly property bool ready: f?.desk ? shot.status !== Image.Loading : true
    Image { id: shot; anchors.fill: parent; cache: false; visible: v.wall < 1; source: v.f?.desk ? "file://" + v.f.desk : ""; fillMode: Image.PreserveAspectCrop }
    // the big file is read in the background, so it never holds up the first picture
    Image { id: pic; anchors.fill: parent; asynchronous: true; source: Theme.wallpaper ? "file://" + Theme.wallpaper : ""; sourceSize: Qt.size(1920, 1080); fillMode: Image.PreserveAspectCrop
        property real in_: status === Image.Ready ? 1 : 0; Behavior on in_ { NumberAnimation { duration: 300 } }
        opacity: in_ * (v.f?.desk ? v.wall : 1); visible: opacity > 0 }
}
