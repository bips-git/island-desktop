import QtQuick
import Quickshell.Io

// Every shortcut that has a description in hyprland.lua, so this list can never be out of date
Item {
    id: k
    required property var sh
    property var groups: []
    implicitHeight: cols.height + 8
    function nice(b) {
        const mods = [[64, "Super"], [4, "Ctrl"], [8, "Alt"], [1, "Shift"]].filter(m => b.modmask & m[0]).map(m => m[1])
        const key = ({ SUPER_L: "", Slash: "/", Delete: "Del", Return: "Enter", Escape: "Esc", "mouse:272": "drag", "mouse:273": "right drag" })[b.key] ?? (b.key.length === 1 ? b.key.toUpperCase() : b.key)
        return mods.concat(key ? [key] : []).join(" + ")
    }
    Process {
        running: true; command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector { onStreamFinished: {
            const g = {}
            for (const b of JSON.parse(text)) {
                const p = (b.description ?? "").split(": "); if (p.length < 2) continue
                const keys = p[2] ?? k.nice(b); if (!g[p[0]]) g[p[0]] = []; g[p[0]].push([keys, p[1]])
            }
            k.groups = ["Island", "Apps", "Screen", "Workspaces", "Windows", "Sound"].filter(n => g[n]).map(n => [n, g[n]])
        } }
    }
    Item {
        id: cols
        x: 8; width: parent.width - 16; height: childrenRect.height
        Repeater {
            model: [["Island", "Apps"], ["Screen", "Workspaces"], ["Windows", "Sound"]]
            Column {
                id: side
                required property var modelData
                required property int index
                x: index * (width + 8); width: (cols.width - 16) / 3; spacing: 8
                Repeater {
                    model: k.groups.filter(g => side.modelData.includes(g[0]))
                    Column {
                        required property var modelData
                        width: side.width; spacing: 2
                        Label { text: parent.modelData[0]; font.bold: true; color: Theme.accent; height: 24 }
                        Repeater {
                            model: parent.modelData[1]
                            Item { required property var modelData; width: parent.width; height: 22
                                Label { width: 196; color: Theme.dim; text: parent.modelData[0] }
                                Label { x: 200; width: parent.width - x; text: parent.modelData[1] } }
                        }
                    }
                }
            }
        }
    }
}
