import QtQuick
import Quickshell
import Quickshell.Io

// The host: password, input, messages and timing. What you see is Eclipse.qml or Aperture.qml (LOCK_FACE, chosen by lock-screen);
// they only draw what is given here. If one can not be loaded, a plain clock is shown and the password still works.
// All movement runs through five numbers. When none of them changes, nothing is drawn.
Item {
    id: f
    required property var auth
    readonly property string desk: Quickshell.env("LOCK_DESK") ?? ""      // picture of the desktop, kept in memory only
    readonly property string style: Quickshell.env("LOCK_FACE") === "aperture" ? "Aperture.qml" : "Eclipse.qml"
    readonly property bool broken: face.status === Loader.Error
    readonly property real unit: height / 720

    property real shut: desk ? 0 : 1          // 0 desktop, 1 locked
    property real out: 0                      // 0 locked, 1 gone
    property real kick: 0                     // a letter: 1 falling to 0
    property real wrong: 0                    // a refusal: up, then back to 0
    property real mx: 0; property real my: 0  // mouse, -1 to 1
    property real letters: shown
    property int shown: auth.busy || auth.opened || settle.running ? held : Math.min(24, pw.text.length)
    property int held: 0
    property bool leaving: false
    property bool caps: false
    readonly property string time: Qt.formatDateTime(clock.date, "HH:mm")
    readonly property string day: clock.date.toLocaleDateString(Qt.locale("en_GB"), "dddd d MMMM")
    readonly property string message: auth.status || (slow.late ? "Checking…" : caps ? "Caps Lock is on" : "")
    readonly property color tone: auth.bad ? Theme.warn : Theme.dim

    Behavior on letters { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    Behavior on mx { SmoothedAnimation { duration: 350; velocity: -1 } }
    Behavior on my { SmoothedAnimation { duration: 350; velocity: -1 } }
    NumberAnimation { id: closing; target: f; property: "shut"; from: 0; to: 1; duration: face.item?.inMs ?? 400; easing.type: Easing.InOutCubic }
    NumberAnimation { id: opening; target: f; property: "out"; from: 0; to: 1; duration: face.item?.outMs ?? 250; easing.type: Easing.InOutCubic; onFinished: f.auth.finish() }
    NumberAnimation { id: hit; target: f; property: "kick"; from: 1; to: 0; duration: 420; easing.type: Easing.OutCubic }
    SequentialAnimation { id: refuse
        NumberAnimation { target: f; property: "wrong"; to: 1; duration: 130; easing.type: Easing.OutQuad }
        PauseAnimation { duration: 500 }
        NumberAnimation { target: f; property: "wrong"; to: 0; duration: 650; easing.type: Easing.InOutQuad } }
    Timer { id: settle; interval: 260; onTriggered: f.held = 0 }
    Timer { id: slow; property bool late: false; interval: 600; running: f.auth.busy; onTriggered: late = true; onRunningChanged: if (!f.auth.busy) late = false }

    // start moving only after the first pictures are really on the screen, or the start would be lost while things load
    property int frames: 0
    FrameAnimation { running: f.desk !== "" && !closing.running && f.shut === 0 && !f.leaving
        onTriggered: if (++f.frames > 3 && (face.item?.ready ?? true) || f.frames > 40) { f.auth.sfx(face.item?.sounds.shut ?? "lock"); closing.start() } }
    Component.onCompleted: { pw.forceActiveFocus(); capsRead.running = true }

    function leave() { if (leaving) return; leaving = true; closing.stop(); auth.sfx(face.item?.sounds.open ?? "unlock"); opening.start() }
    Connections {
        target: f.auth
        function onWrong() { settle.start(); f.auth.sfx("dialog-warning"); refuse.restart(); pw.forceActiveFocus() }
        function onOpening() { f.leave() }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Process { id: capsRead; command: ["sh", "-c", "sleep .05; cat /sys/class/leds/*::capslock/brightness"]; stdout: StdioCollector { onStreamFinished: f.caps = /[1-9]/.test(text) } }

    Rectangle { anchors.fill: parent; color: "#0b0e17" }
    Loader { id: face; anchors.fill: parent; source: f.style; Binding { target: face.item; property: "f"; value: f; when: face.status === Loader.Ready } }
    Item {
        anchors.fill: parent; visible: f.broken
        Label { anchors.centerIn: parent; font { pixelSize: 150; bold: true } text: f.time }
        Label { anchors { horizontalCenter: parent.horizontalCenter; top: parent.verticalCenter; topMargin: 110 } font.pixelSize: 26; text: "•".repeat(f.shown) }
        Label { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 60 } font.pixelSize: 18; color: f.auth.bad ? Theme.warn : Theme.fg; text: f.message }
    }
    Loader {
        source: "Info.qml"; y: f.style === "Aperture.qml" ? 30 * f.unit : parent.height - 46 * f.unit; anchors.horizontalCenter: parent.horizontalCenter
        opacity: Math.max(0, f.shut * 4 - 3) * Math.max(0, 1 - f.out * 5); visible: opacity > 0
    }

    Timer { id: still; interval: 2500; running: true }
    MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: still.running && f.shut === 1 ? Qt.ArrowCursor : Qt.BlankCursor
        onPositionChanged: m => { still.restart(); if (f.shut === 1 && !f.leaving) { f.mx = m.x / width * 2 - 1; f.my = m.y / height * 2 - 1 } }
        onPressed: { still.restart(); pw.forceActiveFocus() } }
    TextInput {
        id: pw
        width: 1; height: 1; opacity: 0; focus: true; echoMode: TextInput.NoEcho; maximumLength: 256
        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhHiddenText
        readOnly: f.auth.busy || f.auth.opened
        property int had: 0
        onTextChanged: { if (text.length > had) { hit.restart(); f.auth.sfx((face.item?.sounds.key ?? "tap").replace("#", (text.length - 1) % 7)) } had = text.length }
        onTextEdited: { f.auth.bad = false; f.auth.status = "" }
        onAccepted: { if (!text) return; f.held = Math.min(24, text.length); f.auth.submit(text); text = "" }
        Keys.onPressed: e => {
            if (f.auth.opened) { e.accepted = true; if (opening.running && f.out > .05) opening.complete() }        // any key: straight to the desktop
            else if (e.key === Qt.Key_CapsLock) capsRead.running = true
        }
        Keys.onEscapePressed: { if (f.auth.opened) return; if (f.auth.practice && !text) Qt.quit(); text = ""; f.auth.bad = false }
    }
}
