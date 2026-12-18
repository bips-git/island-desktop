import QtQuick
// Left click, right click and wheel for anything in the bar
MouseArea {
    id: m
    property bool silent: false
    signal tapped()
    signal menu()
    signal turned(real steps)            // 1 = one wheel notch up; touchpads send parts of it
    hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton
    onClicked: e => { if (!silent) Sfx.play("tap"); e.button === Qt.RightButton ? menu() : tapped() }
    onWheel: w => turned(w.angleDelta.y / 120)
}
