pragma Singleton
import QtQuick
import QtMultimedia
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Wayland

// Every sound of the desktop. The chimes are in ~/.local/share/sounds/sweet/wav (made by make-chimes.py there).
// On/off and loudness: ~/.config/island/settings.json (sounds, loudness), quick settings or Super+Alt+U.
// Quiet while the microphone is used, while recording, and over full screen video, except for what matters.
Singleton {
    id: s
    readonly property string dir: "file://" + Theme.home + "/.local/share/sounds/sweet/wav/"
    readonly property bool on: Theme.saved.sounds
    readonly property var always: ["service-login", "service-logout", "battery-low", "battery-caution", "battery-full", "complete",
        "device-added", "device-removed", "mic-on", "mic-off", "max", "restore", "rec-stop", "power-plug", "power-unplug"]
    property bool ready: false               // what changes while starting is not news
    property bool recording: false
    property bool locked: false              // the cave has its own sounds
    property var players: ({})
    property string last: ""
    property string skipped: ""
    property double lastAt: 0
    function start() {}                      // called once, so that this exists from the beginning

    function why(n) {
        if (!on) return "off"
        if (!ready) return "starting"
        if (n === "battery-caution") return ""
        if (recording) return "recording"
        if (micUsed && !n.startsWith("mic-")) return "microphone in use"
        if (locked && !n.startsWith("battery") && !n.startsWith("power")) return "locked"
        if (always.includes(n)) return ""
        if (ToplevelManager.activeToplevel?.fullscreen) return "full screen"
        return Date.now() - lastAt < (n === last ? 60 : 110) ? "too close to " + last : ""
    }
    function play(n) {
        const no = why(n)
        if (no) { skipped = n + ": " + no; return }
        if (!players[n]) players[n] = maker.createObject(s, { source: dir + n + ".wav" })
        last = n; lastAt = Date.now(); players[n].play()
    }
    function note(part) { play("bright-" + Math.max(0, Math.min(7, Math.floor(part * 8)))) }     // rises with a level
    function toggle() { if (on) play("mic-off"); Theme.saved.sounds = !Theme.saved.sounds; if (on) play("mic-on") }
    Component { id: maker; SoundEffect { volume: Theme.saved.loudness } }
    Timer { interval: 2600; running: true; onTriggered: { trashSoon.triggered(); downSoon.triggered(); s.wasOnline = s.online; s.btBefore = s.btCount; s.ready = true; hello.running = true } }
    Process { id: hello                      // once for every login, not when the island restarts
        command: ["sh", "-c", 'f="$XDG_RUNTIME_DIR/island-hello-$HYPRLAND_INSTANCE_SIGNATURE"; [ -e "$f" ] || { : > "$f"; echo new; }']
        stdout: StdioCollector { onStreamFinished: if (text.trim() === "new") s.play("service-login") } }

    IpcHandler {
        target: "sound"
        function play(name: string): void { if (/^[a-z0-9-]+$/.test(name)) s.play(name) }
        function toggle(): void { s.toggle() }
        function state(): string { return JSON.stringify({ on: s.on, loudness: Theme.saved.loudness, last: s.last, skipped: s.skipped, recording: s.recording, mic: s.micUsed, locked: s.locked }) }
    }
    GlobalShortcut { appid: "island"; name: "sounds"; onPressed: s.toggle() }
    GlobalShortcut { appid: "island"; name: "caps"; onPressed: caps.running = true }
    Process { id: caps; command: ["sh", "-c", "sleep .06; cat /sys/class/leds/*::capslock/brightness"]; stdout: StdioCollector { onStreamFinished: s.play(/[1-9]/.test(text) ? "key-on" : "key-off") } }

    // --- windows and workspaces
    property int ws: Hyprland.focusedWorkspace?.id ?? 0
    Connections {
        target: Hyprland
        function onRawEvent(e) {
            switch (e.name) {
            case "openwindow": s.play("window-open"); break
            case "closewindow": s.play("window-close"); break
            case "workspacev2": { const id = parseInt(e.data); s.play(id < s.ws ? "ws-prev" : "ws-next"); s.ws = id; break }
            case "activespecial": s.play(e.data.startsWith(",") ? "layer-close" : "layer-open"); break
            case "fullscreen": s.play(e.data.startsWith("1") ? "max" : "restore"); break
            case "movewindowv2": s.play("window-move"); break
            case "changefloatingmode": s.play("toggle"); break
            case "urgent": s.play("window-attention"); break
            case "monitoraddedv2": s.play("device-added"); break
            case "monitorremoved": s.play("device-removed"); break
            }
        }
    }

    // --- microphone
    readonly property var mic: Pipewire.defaultAudioSource
    readonly property bool micMuted: mic?.audio?.muted ?? true
    readonly property bool micUsed: micLinks.linkGroups.length > 0
    PwObjectTracker { objects: [s.mic] }
    PwNodeLinkTracker { id: micLinks; node: s.mic }
    onMicMutedChanged: play(micMuted ? "mic-off" : "mic-on")

    // --- network and Bluetooth
    readonly property bool online: Networking.devices.values.some(d => d.connected)
    property bool wasOnline: false
    onOnlineChanged: netSoon.restart()
    Timer { id: netSoon; interval: 900; onTriggered: if (s.ready && s.online !== s.wasOnline) { s.wasOnline = s.online; s.play(s.online ? "network-connectivity-established" : "network-connectivity-lost") } }
    // headphones and speakers; switching Bluetooth itself is in shell.qml
    readonly property int btCount: Pipewire.nodes.values.filter(n => n.name.startsWith("bluez_output")).length
    property int btBefore: 0
    onBtCountChanged: { play(btCount > btBefore ? "device-added" : "device-removed"); btBefore = btCount }

    // --- battery and power
    readonly property var bat: UPower.displayDevice
    readonly property bool plugged: !UPower.onBattery
    onPluggedChanged: play(plugged ? "power-plug" : "power-unplug")
    readonly property int alarm: { const c = Math.round((bat?.percentage ?? 1) * 100); return plugged || c === 0 || c > 20 ? 0 : c > 10 ? 1 : c > 5 ? 2 : 3 }
    property int alarmBefore: 0
    onAlarmChanged: { if (alarm > alarmBefore) play(alarm === 1 ? "battery-low" : "battery-caution"); alarmBefore = alarm }
    readonly property bool full: bat?.state === UPowerDeviceState.FullyCharged
    onFullChanged: if (full) play("battery-full")
    readonly property int mode: PowerProfiles.profile
    onModeChanged: play("toggle")

    // --- USB, told by the kernel
    Process { running: true; command: ["stdbuf", "-oL", "udevadm", "monitor", "--kernel", "--subsystem-match=usb/usb_device"]
        stdout: SplitParser { onRead: l => { if (l.includes("KERNEL[")) { if (l.includes(" add ")) s.play("device-added"); else if (l.includes(" remove ")) s.play("device-removed") } } } }
    // --- copying: only notices that something was copied, never reads it
    Process { running: true; command: ["wl-paste", "--watch", "echo", "copied"]; stdout: SplitParser { onRead: s.play("copy") } }
    // --- files: moved to the trash, trash emptied, download finished
    FolderListModel { id: trash; property int before: -1; folder: "file://" + Theme.home + "/.local/share/Trash/files"; showHidden: true; onCountChanged: trashSoon.restart() }
    Timer { id: trashSoon; interval: 150; onTriggered: { if (trash.before >= 0 && trash.count !== trash.before) s.play(trash.count > trash.before ? "trash" : trash.count === 0 ? "trash-empty" : "toggle"); trash.before = trash.count } }
    FolderListModel { id: down; property var known: null; folder: "file://" + Theme.home + "/Downloads"; showDirs: false; onCountChanged: downSoon.restart(); onDataChanged: downSoon.restart(); onModelReset: downSoon.restart() }
    Timer { id: downSoon; interval: 500; onTriggered: {
        const now = {}
        for (let i = 0; i < down.count; i++) { const n = down.get(i, "fileName"); if (down.get(i, "fileSize") > 0 && !/\.(part|crdownload|tmp|download)$/i.test(n) && down.indexOf(down.folder + "/" + encodeURIComponent(n + ".part")) < 0) now[n] = true }
        if (down.known && Object.keys(now).some(n => !down.known[n])) s.play("complete")
        down.known = now } }
}
