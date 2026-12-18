import QtQuick
import Quickshell.Widgets

// What is playing
Item {
    id: p
    property var player
    implicitHeight: 64; width: parent?.width ?? 0
    ClippingRectangle {
        id: art
        x: 8; width: 48; height: 48; radius: 14; color: Theme.raised; anchors.verticalCenter: parent.verticalCenter
        Glyph { anchors.centerIn: parent; name: "vol"; color: Theme.dim }
        Image { anchors.fill: parent; source: p.player?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(96, 96); asynchronous: true }
    }
    Column {
        anchors { left: art.right; leftMargin: 12; right: keys.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        Label { width: parent.width; font.bold: true; text: p.player?.trackTitle || "Unknown title" }
        Label { width: parent.width; color: Theme.dim; font.pixelSize: 14; visible: text !== ""; text: p.player?.trackArtist ?? "" }
    }
    Grid {
        id: keys
        rows: 1; columnSpacing: 2; anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
        Tap { glyph: "rew"; pad: 9; faint: !p.player?.canGoPrevious; onTapped: p.player?.previous() }
        Tap { glyph: p.player?.isPlaying ? "pause" : "play"; pad: 9; onTapped: p.player?.togglePlaying() }
        Tap { glyph: "fwd"; pad: 9; faint: !p.player?.canGoNext; onTapped: p.player?.next() }
    }
}
