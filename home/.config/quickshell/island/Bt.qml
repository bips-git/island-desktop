import QtQuick

// Bluetooth devices: yours first, then what is found nearby. Only searched while this is open.
Item {
    id: w
    required property var sh
    implicitHeight: 46 + (askBox.visible ? askBox.height + 6 : 0) + list.height
    property string picked: ""
    Component.onCompleted: Blue.viewers++
    Component.onDestruction: Blue.viewers--
    function glyphFor(i) { return /headset|headphone|audio/.test(i) ? "ear" : /phone/.test(i) ? "phone" : /mouse|tablet/.test(i) ? "mouse" : /keyboard/.test(i) ? "keys" : /gaming/.test(i) ? "pad" : "bt" }
    function tap(d) { if (Blue.busy) return; if (d.connected) more(d); else { picked = ""; Blue.connect(d) } }
    function more(d) { if (!d.paired) return tap(d); picked = picked === d.mac ? "" : d.mac }
    Item {
        width: parent.width; height: 42
        Glyph { x: 12; y: 12; name: "bt"; color: Blue.on ? Theme.accent : Theme.dim }
        Label { x: 44; y: Blue.failed === "all" ? 3 : 12; text: "Bluetooth"; font.bold: true }
        Label { x: 44; y: 22; visible: Blue.failed === "all"; text: Blue.why; font.pixelSize: 13; color: Theme.warn }
        Switch { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } checked: Blue.on !== Blue.turning; enabled: Blue.present; opacity: Blue.turning ? .6 : 1; onToggled: Blue.power(!Blue.on) }
    }
    Rectangle {
        id: askBox
        y: 46; width: parent.width; visible: !!Blue.ask; height: col.height + 20; radius: 14; color: Theme.raised
        Column {
            id: col
            x: 12; y: 10; width: parent.width - 24; spacing: 8
            Label { width: parent.width; wrapMode: Text.Wrap; text: Blue.ask?.text ?? "" }
            Label { visible: text !== ""; text: Blue.ask?.code ?? ""; font { pixelSize: 24; bold: true; letterSpacing: 3 } color: Theme.accent }
            Loader { width: parent.width; active: Blue.ask?.kind === "type"; visible: active; sourceComponent: Field { hint: "Code"; onAccepted: if (text.trim()) Blue.answer(text.trim()) } }
            Grid { visible: Blue.ask?.kind === "yes"; rows: 1; columnSpacing: 8
                Pill { strong: true; text: "Yes, connect"; onTapped: Blue.answer("yes") }
                Pill { text: "No"; onTapped: Blue.answer("no") } }
        }
    }
    ListView {
        id: list
        y: askBox.visible ? askBox.y + askBox.height + 6 : 46
        width: parent.width; height: Math.max(44, Math.min(390, contentHeight + footer)); clip: true; spacing: 2; boundsBehavior: Flickable.StopAtBounds
        readonly property real footer: 0
        model: ListModelKeeper { source: Blue.on ? Blue.devices : []; key: "mac" }
        Label { visible: list.count === 0; x: 12; y: 12; width: parent.width - 24; color: Theme.dim; wrapMode: Text.Wrap; text: !Blue.present ? "No Bluetooth adapter found." : Blue.turning ? "One moment…" : Blue.on ? "Looking for devices. Put yours in pairing mode." : "Bluetooth is off." }
        delegate: NetRow {
            id: d
            required property string id_
            readonly property var dev: Blue.devices.find(x => x.mac === id_) ?? null
            readonly property bool working: Blue.busy === id_
            width: list.width
            glyph: w.glyphFor(dev?.icon ?? ""); text: dev?.name ?? ""; on: dev?.connected ?? false
            unfolded: w.picked === id_ && !working
            problem: Blue.failed === id_
            detail: working ? Blue.doing : problem ? Blue.why : on ? "Connected" + (dev.battery >= 0 ? ", battery " + dev.battery + "%" : "") : dev?.paired ? "Saved" : "New"
            onTapped: if (dev) w.tap(dev)
            onMenu: if (dev) w.more(dev)
            more: Item { height: 40
                Pill { x: 44; text: d.on ? "Disconnect" : "Connect"; strong: !d.on; onTapped: { w.picked = ""; d.on ? Blue.disconnect(d.dev) : Blue.connect(d.dev) } }
                Pill { anchors { right: parent.right; rightMargin: 8 } text: "Forget"; onTapped: { w.picked = ""; Blue.forget(d.dev) } } }
        }
    }
}
