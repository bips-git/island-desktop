import QtQuick
// Text on a tilted face: drawn once as a picture, then only moved
Text {
    property real res: 2
    color: Theme.fg; font.family: Theme.font; textFormat: Text.PlainText
    layer { enabled: true; smooth: true; mipmap: true; textureSize: Qt.size(Math.ceil(width * res), Math.ceil(height * res)) }
}
