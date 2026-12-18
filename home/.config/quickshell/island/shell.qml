// The top bar (the moon dial) and everything that opens from it, plus notifications.
// The rest of the desktop is the Hypr ecosystem: hyprlauncher, hyprlock (lock screen and power menu),
// hyprpaper, hyprpolkitagent. Everything here runs in this one process; a panel exists only while it is open.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Services.Mpris
import Quickshell.Services.Notifications
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

ShellRoot {
    id: root
    property string open: ""            // "", settings (the bar's own big form), wallpaper, notes, shortcuts
    property string menu: ""            // "", wifi, bt: a list on top of whatever is open
    property real at: -1                // where the card belongs on the screen, -1 = middle
    property real below: 0
    property string osd: ""             // "", vol, bright
    property var toast: null
    readonly property bool silent: Theme.saved.silent
    readonly property date date: clock.date
    Component.onCompleted: { Quickshell.watchFiles = false; Sfx.start() }     // quitting after a live reload crashes Quickshell 0.3.2; Ctrl+Super+R restarts instead
    onOpenChanged: { if (!open) menu = ""; Sfx.play(open ? "panel-open" : "panel-close") }
    onMenuChanged: if (menu || open) Sfx.play(menu ? "layer-open" : "layer-close")
    onRecordingChanged: if (recording) Sfx.recording = true; else { Sfx.recording = false; Sfx.play("rec-stop") }
    function show(p) {
        if (p === "power" || p === "apps") { menu = ""; open = ""; Quickshell.execDetached(p === "power" ? [Theme.home + "/.local/bin/power-menu"] : ["hyprlauncher"]); return }
        if (p === "wifi" || p === "bt") { at = -1; below = 0; menu = menu === p ? "" : p; return }
        toast = null; osd = ""; menu = ""; at = -1; below = 0; open = open === p ? "" : p }
    function showAt(p, item) { show(p); if (open === p) at = item.mapToItem(null, item.width / 2, 0).x }
    function menuAt(p, item) {
        if (p === "quiet") return showAt("notes", item)
        if (p !== "wifi" && p !== "bt") return
        const c = item.mapToItem(null, item.width / 2, item.height)
        toast = null; osd = ""; if (open !== "settings") open = ""
        at = c.x; below = open ? c.y + 8 : 0; menu = menu === p ? "" : p }
    // the status icons
    function tapIcon(k, item) {
        switch (k) {
        case "bell": showAt("notes", item); break
        case "off": show("power"); break
        case "pause": player?.togglePlaying(); break
        case "rec": tool("rec"); break
        default: show("settings")
        }
    }
    function menuIcon(k, item) {
        switch (k) {
        case "wifi": case "bt": menuAt(k, item); break
        case "bell": flip("quiet"); break
        case "pause": player?.next(); break
        }
    }
    function close() { if (menu) menu = ""; else open = "" }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    // --- sound
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    PwObjectTracker { objects: [root.sink] }
    function setVolume(v) { if (sink?.audio) { sink.audio.muted = false; sink.audio.volume = v } }
    function toggleMute() { if (sink?.audio) sink.audio.muted = !sink.audio.muted }
    property bool ready: false
    Timer { interval: 2500; running: true; onTriggered: root.ready = true }   // no pop-up for the values at login
    onVolumeChanged: pop("vol")
    onMutedChanged: pop("vol")
    function pop(k) { if (!ready || open === "settings") return; osd = k; osdEnd.restart()
        if (k === "bright") noteSoon.restart(); else Sfx.play(muted ? "mic-off" : "audio-volume-change") }
    Timer { id: noteSoon; interval: 120; onTriggered: Sfx.note(root.bright) }
    Timer { id: osdEnd; interval: 1400; onTriggered: root.osd = "" }

    // --- brightness: ~/.local/bin/bright, backlight first, then a dimming shader
    property real bright: 0
    function readBright() { brightRead.running = true }
    readonly property string brightBin: Quickshell.env("HOME") + "/.local/bin/bright"
    property int brightSent: -1
    function setBright(v) { bright = Math.max(.05, v); sendBright() }
    function sendBright() { const p = Math.round(bright * 100); if (brightSet.running || p === brightSent) return
        brightSent = p; brightSet.command = [brightBin, "set", p]; brightSet.running = true }
    Process { id: brightSet; onExited: root.sendBright() }      // one at a time, so a drag ends on its last value
    Process {
        id: brightRead
        command: [root.brightBin, "get"]
        stdout: StdioCollector { onStreamFinished: { const p = parseInt(text); if (p > 0 && !brightSet.running) { root.brightSent = p; root.bright = p / 100 } } }
    }
    Timer { id: brightSoon; interval: 60; onTriggered: root.readBright() }

    // --- Wi-Fi, Bluetooth, battery
    readonly property var wifiDev: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property string wifiName: wifiDev?.networks.values.find(n => n.connected)?.name ?? ""
    readonly property bool btOn: Blue.on
    function readBt() { Blue.read() }
    function setBt(on) { Sfx.play(on ? "bt-on" : "bt-off"); Blue.power(on) }

    readonly property var bat: UPower.displayDevice
    readonly property int charge: Math.round((bat?.percentage ?? 0) * 100)
    readonly property bool charging: !UPower.onBattery
    function span(s) { const all = Math.round(s / 60), h = Math.floor(all / 60), m = all % 60; return h ? `${h} h ${m} min` : `${m} min` }
    readonly property string batteryText: `Battery ${charge}%` + (charging ? (bat?.timeToFull > 0 ? `, full in ${span(bat.timeToFull)}` : ", plugged in") : bat?.timeToEmpty > 0 ? `, ${span(bat.timeToEmpty)} left` : "")
    property int warned: 100
    onChargeChanged: {
        if (charging || charge === 0) { warned = 100; return }
        for (const l of [5, 10, 20]) if (charge <= l && warned > l) { warned = l; Quickshell.execDetached(["notify-send", "-h", "boolean:suppress-sound:true", "-u", l < 20 ? "critical" : "normal", "Battery low", `${charge}% left. Plug in the charger.`]); break }
    }

    // --- what the bar shows
    readonly property string view: open === "settings" ? "open" : osd ? "osd" : toast ? "note" : "idle"
    readonly property bool lone: !!ToplevelManager.activeToplevel?.fullscreen && view !== "open"     // over a full screen window only the message itself
    readonly property string time: Qt.formatTime(clock.date, "HH:mm")
    readonly property string day: clock.date.toLocaleDateString(Qt.locale("en_GB"), "ddd d")
    readonly property string longDay: clock.date.toLocaleDateString(Qt.locale("en_GB"), "dddd d MMMM")
    readonly property real level: osd === "bright" ? bright : muted ? 0 : volume
    readonly property string levelGlyph: osd === "bright" ? "sun" : muted ? "mute" : "vol"
    readonly property var usedSpaces: Hyprland.workspaces.values.map(w => w.id).filter(n => n > 0)
    readonly property int spaces: Math.min(10, Math.max(4, ws, ...usedSpaces))
    readonly property var quick: [
        { k: "wifi", glyph: "wifi", on: Networking.wifiEnabled, text: Networking.wifiEnabled && wifiName || "Wi-Fi" },
        { k: "bt", glyph: "bt", on: Blue.on, text: Blue.linked[0]?.name ?? "Bluetooth" },
        { k: "quiet", glyph: silent ? "belloff" : "bell", on: silent, text: "Silent" },
        { k: "sounds", glyph: Sfx.on ? "vol" : "mute", on: Sfx.on, text: "Sounds" }]
    function flip(k) {
        if (k === "wifi") Networking.wifiEnabled = !Networking.wifiEnabled
        else if (k === "bt") setBt(!Blue.on)
        else if (k === "quiet") Theme.saved.silent = !Theme.saved.silent
        else Sfx.toggle()
    }
    readonly property var tools: [
        { k: "shot", glyph: "camera", text: "Screenshot" }, { k: "rec", glyph: "rec", text: recording ? "Stop" : "Record", hot: recording }, { k: "pick-colour", glyph: "drop", text: "Colour" },
        { k: "wallpaper", glyph: "picture", text: "Wallpaper" }, { k: "shortcuts", glyph: "keys", text: "Shortcuts" }, { k: "power", glyph: "off", text: "Power" }]
    function use(k) { if (k === "power" || k === "wallpaper" || k === "shortcuts") show(k); else tool(k) }
    function setLevel(k, v) { v = Math.max(0, Math.min(1, v)); if (k === "bright") { Sfx.note(v); setBright(v) } else { Sfx.play("audio-volume-change"); setVolume(v) } }
    function turnVolume(steps) { setVolume(Math.max(0, Math.min(1, volume + steps * .05))) }
    property real spaceTurn: 0
    function turnSpace(steps) { spaceTurn += steps; if (Math.abs(spaceTurn) < 1) return; const n = ws - Math.sign(spaceTurn); spaceTurn = 0; if (n > 0 && n <= 10) goto(n) }

    GlobalShortcut { appid: "island"; name: "bt"; onPressed: root.show("bt") }

    // --- music: the one that plays, else the last one that can
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values.find(p => p.canTogglePlaying && p.trackTitle) ?? null
    GlobalShortcut { appid: "island"; name: "play"; onPressed: root.player?.togglePlaying() }
    GlobalShortcut { appid: "island"; name: "next"; onPressed: root.player?.next() }
    GlobalShortcut { appid: "island"; name: "previous"; onPressed: root.player?.previous() }

    // --- notifications
    property var times: ({})
    property var stamps: ({})           // minutes since 1970, for the tape
    readonly property int nowMin: Math.floor(clock.date.getTime() / 60000)
    readonly property string toastPic: toast?.image || ((toast?.appIcon ?? "").startsWith("/") ? "file://" + toast.appIcon : Quickshell.iconPath(toast?.appIcon || "", true))
    readonly property string toastText: (toast?.body ?? "").replace(/<[^>]*>/g, "").replace(/\s+/g, " ").trim()
    function tapToast(right) { tapNote(toast, right); toast = null }
    function tapNote(n, right) {
        if (!n) return
        const a = n.actions.find(x => x.identifier === "default")
        if (right) n.dismiss()
        else if (a) { a.invoke(); n.dismiss() }
        else if (n.actions.length) { if (open !== "notes") show("notes") }
        else n.dismiss()
    }
    readonly property var notes: server.trackedNotifications.values.slice().reverse()
    function clearNotes() { for (const n of server.trackedNotifications.values.slice()) n.dismiss() }
    NotificationServer {
        id: server
        keepOnReload: true; actionsSupported: true; bodyMarkupSupported: false
        onNotification: n => {
            n.tracked = true
            root.times = Object.assign({}, root.times, { [n.id]: Qt.formatTime(new Date(), "HH:mm") })
            root.stamps = Object.assign({}, root.stamps, { [n.id]: Math.floor(Date.now() / 60000) })
            if (root.notes.length > 40) root.notes[root.notes.length - 1].dismiss()
            if (root.silent && n.urgency !== NotificationUrgency.Critical) return
            root.toast = n
            if (!n.hints["suppress-sound"] && n.appName !== "Screenshot" && n.appName !== "Recording") Sfx.play(n.urgency === NotificationUrgency.Critical ? "dialog-warning" : n.hints["category"]?.startsWith("im") ? "message-new-instant" : "message")
            if (n.urgency === NotificationUrgency.Critical) toastEnd.stop(); else toastEnd.restart()
        }
    }
    Timer { id: toastEnd; interval: 5000; onTriggered: root.toast = null }
    Connections { target: root.toast; ignoreUnknownSignals: true; function onClosed() { root.toast = null } }

    // --- screenshot, recording, colour picker: small scripts in ~/.local/bin
    property bool recording: false
    Process { running: true; command: ["pgrep", "-x", "gpu-screen-reco"]; stdout: StdioCollector { onStreamFinished: if (text.trim()) root.recording = true } }
    property string tooling: ""
    function tool(name) { menu = ""; open = ""; tooling = name; toolSoon.restart() }      // wait until the island is small again
    Timer { id: toolSoon; interval: 350; onTriggered: Quickshell.execDetached([Theme.home + "/.local/bin/" + root.tooling]) }

    // --- Hyprland
    readonly property int ws: Hyprland.focusedWorkspace?.id ?? 1
    function goto(n) { Hyprland.dispatch(`hl.dsp.focus({ workspace = "${n}" })`) }
    GlobalShortcut { appid: "island"; name: "apps"; onPressed: root.show("apps") }
    GlobalShortcut { appid: "island"; name: "settings"; onPressed: root.show("settings") }
    GlobalShortcut { appid: "island"; name: "wifi"; onPressed: root.show("wifi") }
    GlobalShortcut { appid: "island"; name: "notes"; onPressed: root.show("notes") }
    GlobalShortcut { appid: "island"; name: "shortcuts"; onPressed: root.show("shortcuts") }
    GlobalShortcut { appid: "island"; name: "wallpaper"; onPressed: root.show("wallpaper") }
    GlobalShortcut { appid: "island"; name: "power"; onPressed: root.show("power") }
    GlobalShortcut { appid: "island"; name: "bright"; onPressed: { brightSoon.restart(); root.pop("bright") } }
    IpcHandler {
        target: "island"
        function panel(name: string): void { root.menu = ""; root.at = -1; root.below = 0; if (name === "wifi" || name === "bt") root.menu = name; else root.open = name === "none" ? "" : name }
        function locked(on: bool): void { Sfx.locked = on }
        function recording(on: bool): void { root.recording = on }
        function state(): string { return JSON.stringify({ loaded: bar.status === Loader.Ready, open: root.open, menu: root.menu, bt: Blue.on, osd: root.osd, toast: !!root.toast, ws: root.ws, volume: root.volume, bright: root.bright, wifi: root.wifiName, battery: root.batteryText, notes: root.notes.length }) }
    }

    // --- wallpaper: hyprpaper draws it; the island only says which one
    function wallpaper() { Quickshell.execDetached(["sh", "-c", 'hyprctl hyprpaper wallpaper ",$1,cover" >/dev/null 2>&1', "_", Theme.wallpaper]) }
    Connections { target: Theme; function onWallpaperChanged() { root.wallpaper() } }
    Timer { interval: 1500; running: true; onTriggered: root.wallpaper() }      // hyprpaper may start after the island

    // --- the bar
    PanelWindow {       // only keeps the space free, so windows never move when the bar itself comes and goes
        anchors { top: true; left: true; right: true }
        implicitHeight: 1; exclusiveZone: 46; color: "transparent"; mask: Region {}
        WlrLayershell.namespace: "island-space"; WlrLayershell.layer: WlrLayer.Bottom
    }
    PanelWindow {
        id: win
        anchors { top: true; left: true; right: true }
        implicitHeight: 660
        exclusionMode: ExclusionMode.Ignore
        // Hyprland keeps a bar it has hidden behind a full screen window invisible, even on the top layer, so it is opened anew for a message
        visible: !root.lone || held || root.osd !== "" || root.toast !== null
        color: "transparent"
        WlrLayershell.namespace: "island"
        WlrLayershell.layer: root.open || root.menu || root.osd || root.toast ? WlrLayer.Overlay : WlrLayer.Top   // also over full screen video
        WlrLayershell.keyboardFocus: root.open || root.menu ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        // clicks reach only the strip, what hangs from it and the card
        mask: Region { item: strip; Region { item: hang } Region { item: card } }
        Item { id: strip; width: root.lone ? 0 : parent.width; height: root.lone ? 0 : 46 }
        Item { id: hang; readonly property rect area: bar.item?.hang ?? Qt.rect(0, 0, 0, 0); x: area.x; y: area.y; width: area.width; height: area.height }
        readonly property bool held: root.open !== "" || root.menu !== ""
        HyprlandFocusGrab { id: grab; windows: [win]; onCleared: { root.menu = ""; root.open = "" } }
        Timer { id: grabSoon; interval: 120; onTriggered: grab.active = win.held }
        onHeldChanged: if (held) grabSoon.restart(); else grab.active = false

        FocusScope {
            anchors.fill: parent; focus: true
            Keys.onEscapePressed: root.close()
            MouseArea { x: hang.x; y: hang.y; width: hang.width; height: hang.height; enabled: root.view === "open"; onClicked: e => { if (mouseY + hang.y < 46 || !bar.item?.inside(mouseX + hang.x, mouseY + hang.y)) root.close() } }     // beside the shape = outside
            Loader {
                id: bar
                anchors.fill: parent
                source: "Dial.qml"
                Binding { target: bar.item; property: "sh"; value: root; when: bar.status === Loader.Ready }
            }
            Card { id: card; sh: root }
        }
    }
}
