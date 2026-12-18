import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.UPower

// Battery, how many notifications (never what they say) and what is playing. Loaded apart, so it can not break the lock.
Row {
    id: r
    property int notes: 0
    readonly property var bat: UPower.displayDevice
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? null
    spacing: 30
    component Bit: Row { property string glyph; property string text; property color tint: Theme.dim; spacing: 8
        Glyph { name: parent.glyph; size: 17; color: parent.tint } Label { text: parent.text; width: Math.min(implicitWidth, 260); color: parent.tint; renderType: Text.QtRendering } }
    Bit { visible: r.bat?.isLaptopBattery ?? false; glyph: UPower.onBattery ? "bat" : "bolt"; text: Math.round((r.bat?.percentage ?? 0) * 100) + "%"; tint: UPower.onBattery && (r.bat?.percentage ?? 1) <= .2 ? Theme.warn : Theme.dim }
    Bit { visible: r.notes > 0; glyph: "bell"; text: r.notes + (r.notes === 1 ? " notification" : " notifications") }
    Bit { visible: !!r.player; glyph: "vol"; text: r.player?.trackTitle ?? "" }
    Process { id: ask; running: true; command: ["timeout", "1", "quickshell", "ipc", "-c", "island", "call", "island", "state"]
        stdout: StdioCollector { onStreamFinished: { try { r.notes = JSON.parse(text).notes ?? 0 } catch (e) {} } } }
    Timer { interval: 60000; running: true; repeat: true; onTriggered: ask.running = true }
}
