import QtQuick
import Quickshell.Networking

// Networks in range. Only searched while this is open.
Item {
    id: w
    required property var sh
    property var dev: sh.wifiDev
    property bool enabled_: Networking.wifiEnabled
    implicitHeight: 46 + list.height
    property string picked: ""             // unfolded network
    property string mode: ""               // "password" or "more"
    property string failed: ""
    property string why: ""
    readonly property var nets: (dev?.networks.values ?? []).filter(n => n.name).sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (Math.round(b.signalStrength * 4) - Math.round(a.signalStrength * 4)) || a.name.localeCompare(b.name))
    property var scanning: null
    function scan() { if (scanning && scanning !== dev) scanning.scannerEnabled = false; scanning = enabled_ ? dev : null; if (scanning) scanning.scannerEnabled = true }
    onDevChanged: scan()
    onEnabled_Changed: scan()
    Component.onCompleted: scan()
    Component.onDestruction: if (scanning) scanning.scannerEnabled = false
    function open(n) { return n.security === WifiSecurityType.Open || n.security === WifiSecurityType.Owe }
    function psk(n) { return [WifiSecurityType.Sae, WifiSecurityType.Wpa2Psk, WifiSecurityType.WpaPsk, WifiSecurityType.Unknown].includes(n.security) }
    function pick(n) {
        failed = ""; why = ""
        if (n.stateChanging) return
        if (n.connected) { more(n); return }
        if (n.known || open(n)) { picked = ""; n.connect(); return }
        if (!psk(n)) { failed = n.name; why = "Needs a user name. Add it once with nmtui."; return }
        if (picked === n.name && mode === "password") { picked = ""; return }
        picked = n.name; mode = "password"
    }
    function more(n) { if (!n.known && !n.connected) return pick(n); if (picked === n.name && mode === "more") picked = ""; else { picked = n.name; mode = "more" } }
    Item {
        width: parent.width; height: 42
        Glyph { x: 12; y: 12; name: "wifi"; color: w.enabled_ ? Theme.accent : Theme.dim }
        Label { x: 44; anchors.verticalCenter: parent.verticalCenter; text: "Wi-Fi"; font.bold: true }
        Switch { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } checked: w.enabled_; onToggled: Networking.wifiEnabled = !Networking.wifiEnabled }
    }
    ListView {
        id: list
        y: 46; width: parent.width; height: Math.max(44, Math.min(390, contentHeight)); clip: true; spacing: 2; boundsBehavior: Flickable.StopAtBounds
        // updating in place keeps the list still, and the password you are typing, while networks come and go
        model: ListModelKeeper { source: w.nets; key: "name" }
        Label { visible: list.count === 0; x: 12; y: 12; width: parent.width - 24; color: Theme.dim; wrapMode: Text.Wrap; text: !w.dev ? "No Wi-Fi card found." : w.enabled_ ? "Looking for networks…" : "Wi-Fi is off." }
        delegate: NetRow {
            id: d
            required property string id_
            readonly property var net: w.nets.find(n => n.name === id_) ?? null
            width: list.width
            strength: net?.signalStrength ?? 0; text: net?.name ?? ""; on: net?.connected ?? false; locked: !!net && !w.open(net)
            unfolded: !!net && w.picked === net.name
            problem: !!net && w.failed === net.name
            detail: !net ? "" : problem ? w.why : net.state === ConnectionState.Disconnecting ? "Disconnecting…" : net.stateChanging ? "Connecting…" : net.connected ? "Connected" : net.known ? "Saved" : ""
            onTapped: w.pick(net)
            onMenu: w.more(net)
            Connections { target: d.net; ignoreUnknownSignals: true
                function onConnectionFailed(reason) {
                    if (d.net.connected) return
                    w.failed = d.net.name; Sfx.play("dialog-warning")
                    const key = reason === ConnectionFailReason.NoSecrets || reason === ConnectionFailReason.WifiAuthTimeout || reason === ConnectionFailReason.WifiClientDisconnected
                    w.why = key && w.psk(d.net) ? "Not accepted. Check the password." : reason === ConnectionFailReason.WifiNetworkLost ? "It went out of range" : "Could not connect"
                    if (key && w.psk(d.net)) { w.picked = d.net.name; w.mode = "password" }
                } }
            more: w.mode === "password" ? cPass : cMore
            Component { id: cPass
                Item { height: 44
                    function go() { if (pass.text.length < 8) { w.failed = d.net.name; w.why = "A password has at least 8 characters"; return } w.failed = ""; w.picked = ""; d.net.connectWithPsk(pass.text) }
                    Field { id: pass; x: 8; width: parent.width - join.width - 24; secret: true; hint: "Password"; onAccepted: parent.go() }
                    Pill { id: join; anchors { right: parent.right; rightMargin: 8 } y: 2; strong: true; text: "Connect"; onTapped: parent.go() } } }
            Component { id: cMore
                Item { height: 40
                    Pill { x: 44; text: d.net?.connected ? "Disconnect" : "Connect"; strong: !d.net?.connected; onTapped: { const c = d.net.connected; w.picked = ""; c ? d.net.disconnect() : d.net.connect() } }
                    Pill { anchors { right: parent.right; rightMargin: 8 } visible: d.net?.known ?? false; text: "Forget"; onTapped: { w.picked = ""; d.net.forget() } } } }
        }
    }
}
