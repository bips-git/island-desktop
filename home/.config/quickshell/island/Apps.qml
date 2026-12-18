import QtQuick
import Quickshell

// App launcher
Item {
    id: a
    required property var sh
    implicitHeight: 52 + list.height + 8
    property var uses: ({})      // most used first; read once, so the list does not jump
    Component.onCompleted: uses = Theme.saved.uses ?? {}
    readonly property var all: DesktopEntries.applications.values.filter(e => !e.noDisplay && !["footclient", "foot-server"].includes(e.id)).sort((x, y) => (uses[y.id] ?? 0) - (uses[x.id] ?? 0) || x.name.localeCompare(y.name))
    readonly property var hits: {
        const q = field.text.trim().toLowerCase()
        if (!q) return all
        const rank = e => { const n = e.name.toLowerCase(); return n.startsWith(q) ? 0 : n.split(/[\s-]/).some(w => w.startsWith(q)) ? 1 : n.includes(q) ? 2
            : [e.genericName, e.comment, ...(e.keywords ?? [])].some(t => (t ?? "").toLowerCase().includes(q)) ? 3 : 9 }
        return all.map(e => [rank(e), e]).filter(p => p[0] < 9).sort((x, y) => x[0] - y[0]).map(p => p[1])
    }
    // "12*7.5" shows the answer; only digits and + - * / ( ) . % ^ are ever calculated
    readonly property string sum: {
        const q = field.text.trim().replace(/,/g, "")
        if (!/^[\d\s+\-*\/().%^]+$/.test(q) || !/\d\s*[+\-*\/%^]/.test(q)) return ""
        const p = q.match(/^(.*[\d)])\s*([+-])\s*(\d+(?:\.\d+)?)%$/)      // 90 + 10% = 99
        const t = p ? `(${p[1]})*(1${p[2]}${p[3]}/100)` : q
        try { const r = eval(t.replace(/\^/g, "**").replace(/(\d+(\.\d+)?)%(?!\s*\d)/g, "($1/100)")); return isFinite(r) ? String(Math.round(r * 1e10) / 1e10) : "" } catch (e) { return "" }
    }
    function enter() {
        const q = field.text.trim()
        if (sum) { Quickshell.execDetached(["wl-copy", sum]); sh.open = "" }
        else if (hits.length) run(hits[list.currentIndex])
        else if (q) { Quickshell.execDetached(["firefox", "--search", q]); sh.open = "" }
    }
    function run(e) { if (!e) return; const id = e.id; Theme.saved.uses = Object.assign({}, Theme.saved.uses, { [id]: (Theme.saved.uses?.[id] ?? 0) + 1 }); e.execute(); sh.open = "" }
    Glyph { x: 12; y: 17; name: "find" }
    TextInput {
        id: field
        anchors { left: parent.left; leftMargin: 44; right: parent.right; rightMargin: 12 }
        height: 52; verticalAlignment: TextInput.AlignVCenter; focus: true; clip: true
        color: Theme.fg; selectionColor: Theme.accent; selectedTextColor: Theme.ink
        font { family: Theme.font; pixelSize: 18 }
        onTextChanged: list.currentIndex = 0
        onAccepted: a.enter()
        Keys.onDownPressed: list.incrementCurrentIndex()
        Keys.onUpPressed: list.decrementCurrentIndex()
        Keys.onTabPressed: list.incrementCurrentIndex()
        Label { anchors.verticalCenter: parent.verticalCenter; visible: !field.text; text: "Type an app name"; color: Theme.dim; font.pixelSize: 18 }
    }
    ListView {
        id: list
        y: 52; width: parent.width; height: Math.max(40, Math.min(8, count) * 42); clip: true; spacing: 2
        model: a.hits; boundsBehavior: Flickable.StopAtBounds; highlightMoveDuration: 0; reuseItems: true
        delegate: Entry {
            required property var modelData
            required property int index
            width: list.width; selected: ListView.isCurrentItem; activeFocusOnTab: false
            icon: Quickshell.iconPath(modelData.icon, true); glyph: "app"; text: modelData.name
            onClicked: a.run(modelData)
        }
        Entry { visible: list.count === 0; selected: true; activeFocusOnTab: false; glyph: a.sum ? "sum" : "web"; text: a.sum || "Search the web"; detail: a.sum ? "Enter copies it" : ""; onClicked: a.enter() }
    }
}
