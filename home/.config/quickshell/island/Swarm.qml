import QtQuick
import QtQuick.Window

// Swarm: the bar is made of specks. Every form is an ordinary picture that is never shown itself;
// swarm.frag draws it as specks and lets them fly from one form to the next. Nothing is drawn while nothing changes.
Item {
    id: s
    property var sh: null
    readonly property string view: sh?.view ?? "idle"
    readonly property bool lone: sh?.lone ?? false
    readonly property real w: width
    readonly property real mid: w / 2
    property real tall: view === "open" ? 330 : 46
    Behavior on tall { NumberAnimation { duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.settle } }
    readonly property rect hang: lone ? (view === "idle" ? Qt.rect(0, 0, 0, 0) : Qt.rect(mid - 330, 0, 660, 46)) : tall > 47 ? Qt.rect(0, 0, w, tall) : Qt.rect(0, 0, 0, 0)
    readonly property real dot: Math.max(2, Math.round(2 * Screen.devicePixelRatio)) / Screen.devicePixelRatio    // whole pixels, or the specks shimmer

    property string was: "idle"
    property string is_: "idle"
    property real part: 1
    property real stir: 0
    NumberAnimation { id: fly; target: s; property: "part"; from: 0; to: 1; duration: 620; easing.type: Easing.InOutQuad }
    NumberAnimation { id: shake; target: s; property: "stir"; from: 1; to: 0; duration: 480; easing.type: Easing.OutCubic }
    onViewChanged: { if (view === is_) return; was = is_; is_ = view; look.seed = Math.random() * 50; fly.restart() }
    readonly property string kick: (sh?.time ?? "") + (sh?.player?.isPlaying ? sh.player.trackTitle : "") + (sh?.ws ?? 0)
    onKickChanged: { look.seed = Math.random() * 50; shake.restart() }

    Rectangle { visible: !s.lone || s.view !== "idle"; x: s.lone ? s.mid - 330 : 0; width: s.lone ? 660 : parent.width; height: s.tall; radius: s.lone ? 14 : 0; color: Theme.bg }

    component Big: Text { color: Theme.fg; font { family: Theme.font; pixelSize: 23; bold: true } textFormat: Text.PlainText; renderType: Text.CurveRendering; elide: Text.ElideRight }
    component Blocks: Item {          // a level as upright strokes that sit on the speck grid
        id: bl
        property real value
        property real step: s.dot * 4
        Repeater { model: Math.floor(bl.width / bl.step); Rectangle { required property int index; x: index * bl.step; width: s.dot * 2; height: bl.height; color: (index + .5) * bl.step / bl.width < bl.value ? Theme.accent : Theme.faint } }
    }
    component Form: Item {
        property string name
        readonly property bool needed: s.is_ === name || (s.was === name && fly.running)
        width: s.w; height: 46; visible: needed
    }
    function inside(x, y) { return true }
    function grid(x) { return Math.round(x / dot) * dot }

    Form {
        id: fIdle; name: "idle"
        Repeater {
            model: s.sh?.spaces ?? 4
            Rectangle {
                required property int index
                readonly property bool here: index + 1 === s.sh?.ws
                readonly property bool used: s.sh?.usedSpaces.includes(index + 1) ?? false
                width: here ? s.dot * 12 : used ? s.dot * 6 : s.dot * 4; height: width; radius: here ? 6 : width / 2; color: here ? Theme.accent : used ? Theme.fg : Theme.faint
                x: s.grid(s.spot(index) - width / 2); y: s.grid(23 - height / 2)
            }
        }
        Num { text: s.sh?.time ?? ""; size: 30; pen: 4.6; x: s.grid(s.mid - width / 2); y: 8 }
        Big { visible: !!s.sh?.player?.isPlaying; x: s.mid + 72; y: 9; width: Math.min(implicitWidth, 150); text: s.sh?.player?.trackTitle ?? ""; color: Theme.accent; font.pixelSize: 20 }
        Repeater {
            model: s.status
            Item { required property var modelData
                x: modelData.x
                Glyph { visible: !!modelData.glyph; name: modelData.glyph || "app"; size: 24; pen: 2.5; y: 11; color: modelData.hot ? Theme.warn : modelData.faint ? Theme.faint : modelData.lit ? Theme.accent : Theme.fg }
                Num { visible: !!modelData.word; y: 13; size: 20; pen: 4.8; text: modelData.word ?? ""; color: modelData.hot ? Theme.warn : Theme.fg } }
        }
    }
    function spot(i) { return mid - 130 - ((sh?.spaces ?? 4) - 1 - i) * 30 }
    readonly property var status: {
        if (!sh) return []
        let x = mid + 244
        const out = [], add = (o, wide) => { o.x = x; o.wide = wide; out.push(o); x += wide + 12 }
        if (sh.recording) add({ k: "rec", glyph: "rec", hot: true }, 26)
        add({ k: "bell", glyph: sh.silent ? "belloff" : "bell", lit: sh.notes.length > 0 }, 26)
        add({ k: "bt", glyph: "bt", faint: !Blue.on }, 26)
        add({ k: "wifi", glyph: "wifi", faint: !sh.wifiName }, 26)
        add({ k: "bat", word: sh.charge + "%", hot: !sh.charging && sh.charge <= 20 }, 52)
        add({ k: "off", glyph: "off" }, 26)
        return out
    }
    Form {
        id: fOsd; name: "osd"
        property string kind: "vol"
        Connections { target: s.sh; function onOsdChanged() { if (s.sh.osd) fOsd.kind = s.sh.osd } }
        readonly property real value: kind === "bright" ? s.sh?.bright ?? 0 : s.sh?.muted ? 0 : s.sh?.volume ?? 0
        Glyph { x: s.mid - 262; y: 10; size: 26; pen: 2.6; name: fOsd.kind === "bright" ? "sun" : s.sh?.muted ? "mute" : "vol" }
        Blocks { x: s.grid(s.mid - 216); y: s.grid(11); width: 400; height: s.dot * 12; value: fOsd.value }
        Num { x: s.mid + 206; y: 11; size: 24; pen: 4.8; text: Math.round(fOsd.value * 100) }
    }
    Form {
        id: fNote; name: "note"
        property string title; property string body
        readonly property var now: s.sh?.toast ?? null
        onNowChanged: if (now) { if (s.view === "note" && title) shake.restart(); title = now.summary || now.appName; body = s.sh.toastText }
        Row { x: s.grid(s.mid - width / 2); y: 8; spacing: 14
            Big { id: n1; text: fNote.title; color: Theme.accent; width: Math.min(implicitWidth, 300) }
            Big { visible: text !== ""; text: fNote.body; width: Math.min(implicitWidth, (s.lone ? 600 : Math.min(s.w - 60, 1000)) - n1.width) } }
    }
    Form {
        id: fOpen; name: "open"; height: 330
        Num { text: s.sh?.time ?? ""; size: 78; pen: 4; x: s.grid(s.mid - 340 - width / 2); y: 34 }
        Big { x: s.mid - 340 - width / 2; y: 130; text: s.sh?.longDay ?? ""; font.pixelSize: 25 }
        Blocks { x: s.grid(s.mid - 40); y: s.grid(30); width: 420; height: s.dot * 16; value: s.sh?.muted ? 0 : s.sh?.volume ?? 0 }
        Blocks { x: s.grid(s.mid - 40); y: s.grid(80); width: 420; height: s.dot * 16; value: s.sh?.bright ?? 0 }
        Glyph { x: s.mid - 88; y: 31; size: 30; pen: 2.6; name: s.sh?.muted ? "mute" : "vol" }
        Glyph { x: s.mid - 88; y: 81; size: 30; pen: 2.6; name: "sun" }
        Repeater { model: 4; Glyph { required property int index; readonly property var q: s.sh?.quick[index]; x: s.quickX(index) + 5; y: 136; size: 40; pen: 2.4; name: q?.glyph ?? "app"; color: q?.on ? Theme.accent : Theme.faint } }
    }
    function quickX(i) { return mid - 40 + 8 + i * 116 }

    component Eye: ShaderEffectSource { hideSource: true; visible: false; live: sourceItem.needed; smooth: true; textureSize: Qt.size(Math.ceil(sourceItem.width * Screen.devicePixelRatio), Math.ceil(sourceItem.height * Screen.devicePixelRatio)) }
    Eye { id: eIdle; sourceItem: fIdle }
    Eye { id: eOsd; sourceItem: fOsd }
    Eye { id: eNote; sourceItem: fNote }
    Eye { id: eOpen; sourceItem: fOpen }
    readonly property var eyes: ({ idle: eIdle, osd: eOsd, note: eNote, open: eOpen })
    ShaderEffect {
        id: look
        width: s.w; height: Math.max(46, s.tall); visible: !s.lone || s.view !== "idle"
        property size size: Qt.size(width, height)
        property var before: s.eyes[s.was]
        property var after: s.eyes[s.is_]
        property size sizeA: Qt.size(s.w, s.was === "open" ? 330 : 46)
        property size sizeB: Qt.size(s.w, s.is_ === "open" ? 330 : 46)
        property point mouse: Qt.point(-999, -999)
        property real part: s.part
        property real stir: s.stir
        property real pitch: s.dot
        property real seed: 3
        fragmentShader: "swarm.frag.qsb"
    }
    HoverHandler { onPointChanged: look.mouse = hovered ? Qt.point(point.position.x, point.position.y) : Qt.point(-999, -999); onHoveredChanged: if (!hovered) look.mouse = Qt.point(-999, -999) }

    // --- where you can click
    Press { width: parent.width; height: 46; enabled: s.view !== "open"; silent: true
        onTapped: { Sfx.play("tap"); s.view === "note" ? s.sh.tapToast(false) : s.sh.show("settings") }
        onMenu: s.view === "note" ? s.sh.tapToast(true) : s.sh.show("notes")
        onTurned: n => s.sh.turnVolume(n) }
    Item {
        anchors.fill: parent; visible: s.view === "idle" && !s.lone
        Repeater { model: s.sh?.spaces ?? 4; Press { required property int index; x: s.spot(index) - 15; width: 30; height: 46; onTapped: s.sh.goto(index + 1); onTurned: n => s.sh.turnSpace(n) } }
        Press { visible: !!s.sh?.player?.isPlaying; x: s.mid + 70; width: 160; height: 46; onTapped: s.sh.player.togglePlaying(); onMenu: s.sh.player.next(); onTurned: n => s.sh.turnVolume(n) }
        Repeater {
            model: s.status.map(o => o.k)
            Press {
                id: hit
                required property string modelData
                readonly property var it: s.status.find(o => o.k === modelData) ?? { x: 0, wide: 0 }
                x: it.x - 6; width: it.wide + 12; height: 46
                onTapped: s.sh.tapIcon(modelData, hit)
                onMenu: s.sh.menuIcon(modelData, hit)
                onTurned: n => s.sh.turnVolume(n)
            }
        }
    }
    Loader {
        active: s.view === "open" || s.tall > 60; width: parent.width; height: s.tall; clip: true; enabled: s.view === "open"
        opacity: Math.max(0, Math.min(1, (s.tall - 180) / 130))
        sourceComponent: Item {
            id: big
            Component.onCompleted: { s.sh.readBright(); s.sh.readBt() }
            component Slide: MouseArea {
                property string k
                property bool onGlyph: false
                x: s.mid - 92; width: 478; height: 42; cursorShape: Qt.PointingHandCursor
                function at(e) { s.sh.setLevel(k, (e.x - 52) / 420) }
                onPressed: e => { onGlyph = e.x < 44; if (!onGlyph) at(e) }
                onPositionChanged: e => { if (!onGlyph) at(e) }
                onClicked: if (onGlyph && k === "vol") s.sh.toggleMute()
                onWheel: n => s.sh.setLevel(k, (k === "vol" ? s.sh.volume : s.sh.bright) + n.angleDelta.y / 120 * .05)
            }
            Slide { k: "vol"; y: 25 }
            Slide { k: "bright"; y: 75 }
            Repeater {
                model: 4
                Item { id: qk
                    required property int index
                    readonly property var q: s.sh.quick[index]
                    x: s.quickX(index); y: 130; width: 50; height: 50
                    Label { y: 52; x: 25 - width / 2; width: Math.min(implicitWidth, 108); text: qk.q.text; font.pixelSize: 13; color: Theme.dim }
                    Press { anchors { fill: parent; leftMargin: -26; rightMargin: -26; bottomMargin: -20 } silent: true; onTapped: { Sfx.play(qk.q.on ? "key-off" : "key-on"); s.sh.flip(qk.q.k) } onMenu: s.sh.menuAt(qk.q.k, qk) }
                }
            }
            Label { width: 400; x: s.mid - 540; horizontalAlignment: Text.AlignHCenter; y: 166; color: Theme.dim; text: s.sh.batteryText }
            Modes { width: 300; x: s.mid - 490; y: 200 }
            Media { width: 340; x: s.mid - 510; y: 248; visible: !!s.sh.player; player: s.sh.player }
            Repeater { model: 6; Tool { required property int index; readonly property var tool: s.sh.tools[index]; width: 76; x: s.mid - 58 + index * 76; y: 232; glyph: tool.glyph; text: tool.text; hot: tool.hot ?? false; onTapped: s.sh.use(tool.k) } }
        }
    }
}
