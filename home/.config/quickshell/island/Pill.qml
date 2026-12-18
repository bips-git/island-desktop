import QtQuick
// A small button with a word on it
Rectangle {
    id: p
    property string text
    property bool strong: false
    signal tapped()
    activeFocusOnTab: true
    Keys.onReturnPressed: tapped()
    Keys.onSpacePressed: tapped()
    implicitWidth: l.implicitWidth + 26; implicitHeight: 30; radius: 15
    color: strong ? Theme.accent : m.containsMouse || activeFocus ? Theme.faint : Theme.bg
    border { width: activeFocus ? 2 : 0; color: Theme.fg }
    Label { id: l; anchors.centerIn: parent; text: p.text; font.pixelSize: 14; color: p.strong ? Theme.ink : Theme.fg }
    Press { id: m; anchors.fill: parent; acceptedButtons: Qt.LeftButton; onTapped: p.tapped() }
}
