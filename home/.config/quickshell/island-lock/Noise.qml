import QtQuick
import QtMultimedia
import Quickshell
import Quickshell.Io

// Sounds of the lock. Loaded apart from it: if sound fails, locking and unlocking still work.
Scope {
    id: n
    readonly property string home: Quickshell.env("HOME")
    readonly property var set: { try { return JSON.parse(file.text()) } catch (e) { return {} } }
    readonly property bool on: set.sounds ?? true
    FileView { id: file; path: (Quickshell.env("ISLAND_CONF") || n.home + "/.config/island") + "/settings.json"; blockLoading: true; printErrors: false }
    property var made: ({})
    function ready(x) { if (!made[x]) made[x] = one.createObject(n, { source: "file://" + home + "/.local/share/sounds/sweet/wav/" + x + ".wav" }); return made[x] }
    function play(x) { if (on) ready(x).play() }
    Component { id: one; SoundEffect { volume: n.set.loudness ?? .5 } }
}
