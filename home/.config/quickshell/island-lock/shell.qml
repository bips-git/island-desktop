// Lock screen, started by ~/.local/bin/lock-screen. The password goes only to PAM.
// The one way to unlock is PamResult.Success; it ends with exit code 10.
// If this crashes, Hyprland keeps the screen locked and lock-screen starts another locker.
import QtQuick
import Quickshell
import Quickshell.Services.Pam
import Quickshell.Wayland

ShellRoot {
    id: root
    settings.watchFiles: false
    readonly property bool practice: Quickshell.env("LOCK_TRY") === "1"
    property string secret: ""
    property string status: practice ? "Practice, nothing is locked. Enter your password or press Esc." : ""
    property bool bad: false
    property bool busy: false
    property bool opened: false
    LazyLoader { id: noise; source: "Noise.qml"; active: true }
    function sfx(n) { noise.item?.play(n) }
    readonly property var voice: noise.item
    signal wrong()
    signal opening()
    function finish() { if (opened) { lock.locked = false; Qt.callLater(() => Qt.exit(10)) } }
    Timer { id: leave; interval: 2500; onTriggered: root.finish() }     // the way out ends sooner; this is only in case it gets stuck

    function submit(text) {
        if (busy || opened || text === "") return
        secret = text; status = ""; bad = false; busy = true
        if (!pam.start()) fail("The password check did not start.")
    }
    function fail(why) { secret = ""; busy = false; bad = true; status = why; wrong() }
    PamContext {
        id: pam
        config: "hyprlock"
        property string told: ""
        onPamMessage: {
            if (responseRequired) { respond(root.secret); root.secret = "" }
            else if (message) told = message
        }
        onCompleted: result => {
            const t = told; told = ""; root.secret = ""
            if (result === PamResult.Success) { root.opened = true; root.opening(); leave.start() }
            else root.fail(t || "Wrong password. Try again.")
        }
    }
    WlSessionLock {
        id: lock
        locked: !root.practice
        WlSessionLockSurface { color: "#0b0e17"; Face { anchors.fill: parent; auth: root } }
    }
    LazyLoader {
        active: root.practice
        PanelWindow {
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            Face { anchors.fill: parent; auth: root }
        }
    }
}
