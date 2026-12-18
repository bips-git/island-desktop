import QtQuick
// One line to type in. `secret` hides it, the word at its end shows it again.
Rectangle {
    id: f
    property string hint
    property bool secret: false
    property bool shown: false
    property alias text: t.text
    signal accepted()
    height: 34; radius: 12; color: Theme.bg
    Component.onCompleted: t.forceActiveFocus()
    TextInput {
        id: t
        anchors { fill: parent; leftMargin: 12; rightMargin: f.secret ? 52 : 12 }
        verticalAlignment: TextInput.AlignVCenter; clip: true; echoMode: f.secret && !f.shown ? TextInput.Password : TextInput.Normal
        inputMethodHints: f.secret ? Qt.ImhSensitiveData | Qt.ImhNoPredictiveText : Qt.ImhNone
        color: Theme.fg; selectionColor: Theme.accent; selectedTextColor: Theme.ink; font { family: Theme.font; pixelSize: 15 }
        onAccepted: f.accepted()
        Label { anchors.verticalCenter: parent.verticalCenter; visible: !t.text; color: Theme.dim; text: f.hint }
    }
    Label { visible: f.secret; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: f.shown ? "Hide" : "Show"; font.pixelSize: 13; color: Theme.accent
        MouseArea { anchors { fill: parent; margins: -8 } cursorShape: Qt.PointingHandCursor; onClicked: f.shown = !f.shown } }
}
