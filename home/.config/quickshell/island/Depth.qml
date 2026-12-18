import QtQuick
// Sits dz in front of its parent, inside something placed with Space.place()
Item {
    property real dz: 0
    transform: Matrix4x4 { matrix: Qt.matrix4x4(1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, dz, 0, 0, 0, 1) }
}
