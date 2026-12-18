pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Bluetooth. State comes from BlueZ as JSON (busctl); searching, pairing and connecting go through one bluetoothctl
// that only runs while the list is open or something is still being connected.
Singleton {
    id: b
    property bool present: true
    property bool on: false
    property bool turning: false             // being switched on or off
    property var devices: []                 // { mac, name, icon, paired, connected, battery, rssi }
    readonly property var linked: devices.filter(d => d.connected)
    property int viewers: 0
    property string busy: ""                 // address being worked on
    property string doing: ""
    property string failed: ""               // address, and what went wrong
    property string why: ""
    property var ask: null                   // { kind: "yes" | "type" | "show", text, code }
    readonly property bool talking: viewers > 0 || busy !== ""

    function read() { if (!state.running) state.running = true }
    Process {
        id: state
        command: ["busctl", "--system", "--json=short", "--timeout=4", "call", "org.bluez", "/", "org.freedesktop.DBus.ObjectManager", "GetManagedObjects"]
        stdout: StdioCollector { onStreamFinished: b.take(text) }
    }
    function take(text) {
        let all
        try { all = JSON.parse(text).data[0] } catch (e) { present = false; on = false; devices = []; return }
        const list = []
        let found = false, power = false
        for (const path in all) {
            const a = all[path]["org.bluez.Adapter1"], d = all[path]["org.bluez.Device1"], v = k => d[k]?.data
            if (a) { found = true; power = power || a.Powered?.data === true }
            if (!d) continue
            const named = v("Name") !== undefined
            if (!named && !v("Paired")) continue          // nameless beacons of strangers
            list.push({ mac: v("Address"), name: v("Alias") || v("Name") || v("Address"), icon: v("Icon") ?? "", paired: !!v("Paired"), connected: !!v("Connected"),
                battery: all[path]["org.bluez.Battery1"]?.Percentage?.data ?? -1, rssi: v("RSSI") ?? -200 })
        }
        // found ones by name, not by signal, so rows do not jump while you aim
        list.sort((x, y) => (y.connected - x.connected) || (y.paired - x.paired) || x.name.localeCompare(y.name) || x.mac.localeCompare(y.mac))
        present = found; on = power
        if (JSON.stringify(list) !== JSON.stringify(devices)) devices = list
    }
    Timer { interval: 1500; running: b.talking; repeat: true; triggeredOnStart: true; onTriggered: b.read() }
    Component.onCompleted: read()

    function power(want) {
        if (turning) return
        turning = true; why = ""; failed = ""
        powerSet.command = ["sh", "-c", want ? "rfkill unblock bluetooth; for i in 1 2 3 4 5 6; do sleep .4; bluetoothctl power on | grep -q succeeded && exit 0; done; exit 1" : "bluetoothctl power off"]
        powerSet.want = want; powerSet.running = true
    }
    Process { id: powerSet; property bool want; onExited: code => { b.turning = false; if (want && code) { b.failed = "all"; b.why = "Could not switch Bluetooth on" } b.read(); if (want && !code) b.search() } }

    // --- the conversation
    onTalkingChanged: if (talking) { tail = ""; talk.running = true } else { ask = null; talk.running = false }
    onViewersChanged: if (viewers > 0) { why = ""; failed = "" }
    function say(line) { if (talk.running) talk.write(line + "\n") }
    function search() { if (on && viewers > 0) say("scan on") }
    onOnChanged: search()
    Process {
        id: talk
        command: ["stdbuf", "-o0", "bluetoothctl", "--agent", "KeyboardDisplay"]
        stdinEnabled: true
        stdout: SplitParser { splitMarker: ""; onRead: t => b.hear(t) }
        onStarted: hello.restart()
        onExited: { if (b.busy) b.end("Bluetooth stopped answering"); if (b.viewers > 0) again.restart() }
    }
    Timer { id: hello; interval: 500; onTriggered: { b.say("default-agent"); b.search() } }
    Timer { id: again; interval: 2000; onTriggered: if (b.talking && !talk.running) talk.running = true }
    property string tail: ""
    function hear(t) {
        const clean = (tail + t).replace(/\x1b\[[0-9;?]*[A-Za-z]/g, "").replace(/[\r\x01\x02]/g, "")
        const cut = clean.lastIndexOf("\n"), rows = cut < 0 ? [] : clean.slice(0, cut).split("\n")
        tail = clean.slice(cut + 1).slice(-400)
        for (const r of rows) line(r)
        if (/\[agent\] .*:\s*$/.test(tail)) { line(tail); tail = "" }      // questions come without a line end
    }
    function line(r) {
        let m
        if ((m = r.match(/Confirm passkey (\d+)/))) ask = { kind: "yes", text: "Does the device show this code?", code: m[1] }
        else if (/Accept pairing|Authorize service/.test(r)) ask = { kind: "yes", text: "Allow this device to connect?", code: "" }
        else if (/Enter (PIN code|passkey)/.test(r)) ask = { kind: "type", text: "Type the code the device shows", code: "" }
        else if ((m = r.match(/\[agent\] (?:Passkey|PIN code): (\w+)/))) ask = { kind: "show", text: "Type this on the device, then Enter", code: m[1] }
        else if (/Request canceled/.test(r)) ask = null
        else if (!busy) return
        else if (/Pairing successful/.test(r)) { ask = null; say("trust " + busy); doing = "Connecting…"; say("connect " + busy); limit.restart() }
        else if (/Connection successful|Successful disconnected|Disconnection successful|Device has been removed/.test(r)) end("")
        else if ((m = r.match(/Failed to (?:pair|connect|disconnect|remove)\w*:?\s*(.*)/i))) end(reason(m[1]))
        else if (/Device \S+ not available/.test(r)) end("It is not in range any more")
    }
    function reason(t) {
        return /AuthenticationFailed|AuthenticationRejected/.test(t) ? "The code was wrong or refused" : /AuthenticationCanceled/.test(t) ? "Pairing was cancelled"
            : /AuthenticationTimeout/.test(t) ? "The device did not answer in time" : /page-timeout|ConnectionAttemptFailed|Host is down/i.test(t) ? "No answer. Is it switched on and near?"
            : /profile-unavailable/.test(t) ? "No sound service for it. Is PipeWire running?" : /AlreadyExists/.test(t) ? "Already paired" : "It did not work. Put the device in pairing mode and try again"
    }
    function begin(mac, word) { if (busy) return false; busy = mac; doing = word; failed = ""; why = ""; limit.restart(); return true }
    function end(problem) { if (problem) { failed = busy; why = problem; Sfx.play("dialog-warning") } busy = ""; doing = ""; ask = null; limit.stop(); read() }
    Timer { id: limit; interval: 40000; onTriggered: { b.say("cancel-pairing"); b.end("No answer. Is it switched on and near?") } }
    function connect(d) { if (begin(d.mac, d.paired ? "Connecting…" : "Pairing…")) say((d.paired ? "connect " : "pair ") + d.mac) }
    function disconnect(d) { if (begin(d.mac, "Disconnecting…")) say("disconnect " + d.mac) }
    function forget(d) { if (begin(d.mac, "Removing…")) say("remove " + d.mac) }
    function answer(t) { say(t); ask = null }
}
