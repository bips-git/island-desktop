import QtQuick

// Apps, notifications, wallpapers, shortcuts, Wi-Fi and Bluetooth: one card that drops from where it was asked for
Rectangle {
    id: c
    required property var sh
    readonly property string what: sh.menu || (sh.open === "settings" ? "" : sh.open)
    property string held: ""               // stays until the card has faded out
    onWhatChanged: if (what) held = what
    readonly property real wide: ({ apps: 560, shortcuts: 1120, wifi: 380, bt: 380 })[held] ?? 480
    readonly property real middle: sh.at < 0 ? parent.width / 2 : sh.at
    width: Math.min(wide, parent.width - 20)
    x: Math.max(10, Math.min(parent.width - width - 10, middle - width / 2))
    readonly property real tall: Math.min((body.item?.implicitHeight ?? 60) + 20, 580)
    y: Math.max(52, Math.min(sh.below, parent.height - tall - 8))
    height: shown > 0 ? tall : 0
    Behavior on height { enabled: c.shown === 1; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    radius: 24; color: Theme.bg; border { width: 1.5; color: Theme.raised } clip: true
    property real shown: what ? 1 : 0
    Behavior on shown { NumberAnimation { duration: c.what ? 220 : 130; easing.type: Easing.OutCubic } }
    visible: shown > 0; opacity: shown
    transform: Scale { origin { x: Math.max(0, Math.min(c.width, c.middle - c.x)) } xScale: .9 + .1 * c.shown; yScale: .8 + .2 * c.shown }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: {} }
    Loader {
        id: body
        x: 10; y: 10; width: parent.width - 20; height: item?.implicitHeight ?? 0
        active: c.shown > 0; focus: true; enabled: c.what !== ""
        sourceComponent: ({ apps: cApps, wifi: cWifi, bt: cBt, wallpaper: cWalls, shortcuts: cShortcuts, notes: cNotes })[c.held] ?? null
        onLoaded: item.forceActiveFocus()
    }
    Component { id: cApps; FocusScope { implicitHeight: i.implicitHeight; Apps { id: i; anchors.fill: parent; focus: true; sh: c.sh } Component.onCompleted: i.forceActiveFocus() } }
    Component { id: cWifi; Wifi { sh: c.sh } }
    Component { id: cBt; Bt { sh: c.sh } }
    Component { id: cShortcuts; Shortcuts { sh: c.sh } }
    Component { id: cWalls; Walls { sh: c.sh } }
    Component { id: cNotes; Notes { sh: c.sh } }
}
