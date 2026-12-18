import QtQuick

// Day tape: the day on a drum, now in the middle. Notifications stay pinned at the time they came;
// ahead are the end of the battery and, if a place is set, sunset.
Item {
    id: t
    property var sh: null
    readonly property string view: sh?.view ?? "idle"
    readonly property bool lone: sh?.lone ?? false
    readonly property real w: width
    property real tall: view === "open" ? 362 : 44
    Behavior on tall { NumberAnimation { duration: 400; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.settle } }
    readonly property rect hang: lone ? Qt.rect(lens.x, 0, lens.width, 49) : Qt.rect(0, 0, w, Math.max(49, tall))
    readonly property int now: sh?.nowMin ?? 0              // minutes since 1970
    readonly property int zone: -(sh?.date.getTimezoneOffset() ?? 0)
    property real aim: 0                                    // minutes away from now
    property real off: aim
    Behavior on off { SpringAnimation { spring: 5; damping: .42; epsilon: .2 } }
    Timer { id: home; interval: 1800; onTriggered: t.aim = 0 }
    function inside(x, y) { return true }
    function turn(steps) { aim = Math.max(-720, Math.min(720, aim - steps * 30)); home.restart() }
    readonly property real perMin: 170 / 60
    readonly property real drum: Math.max(300, w / 2 * .97)
    function angle(min) { return (min - now - off) * perMin / drum }
    function px(min) { return w / 2 + drum * Math.sin(Math.max(-1.57, Math.min(1.57, angle(min)))) }
    function face(min) { const a = angle(min); return Math.abs(a) < 1.5 ? Math.cos(a) : 0 }
    // the status on both sides covers the ends of the drum
    function seen(x) { return Math.max(0, Math.min(1, (x - sideL.width - 24) / 90, (w - sideR.width - 30 - x) / 90)) }
    function clockOf(min) { const m = ((Math.round(min) + zone) % 1440 + 1440) % 1440, p = n => String(n).padStart(2, "0"); return p(Math.floor(m / 60)) + ":" + p(m % 60) }

    Rectangle { width: parent.width; height: t.tall; color: Theme.bg; visible: !t.lone
        Rectangle { width: parent.width; height: 44; gradient: Gradient { orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Theme.bg } GradientStop { position: .5; color: Qt.alpha(Theme.raised, .6) } GradientStop { position: 1; color: Theme.bg } } }
        Rectangle { width: parent.width; height: 1.5; anchors.bottom: parent.bottom; color: Theme.raised } }
    Press { width: parent.width; height: 44; visible: !t.lone; silent: true; onTapped: { Sfx.play("tap"); t.sh.show("settings") } onMenu: t.sh.show("notes"); onTurned: s => t.turn(s) }

    Item {
        anchors.fill: parent; visible: !t.lone
        Repeater {
            model: 115                                      // a mark every ten minutes, as many as the drum shows
            Item {
                required property int index
                readonly property int min: (Math.floor((t.now + t.off + t.zone) / 10) - 57 + index) * 10 - t.zone
                readonly property int part: (((min + t.zone) % 60) + 60) % 60
                readonly property real f: t.face(min)
                x: t.px(min); opacity: Math.pow(f, 1.3) * t.seen(x); visible: opacity > .02
                Rectangle { x: -width / 2; y: 4; width: parent.part ? 1.2 : 1.8; height: parent.part === 0 ? 9 : parent.part === 30 ? 6 : 4; color: parent.part ? Theme.faint : Theme.dim }
                Label { visible: parent.part === 0 && !pins.near(parent.min); x: -width / 2; y: 15; text: t.clockOf(parent.min).slice(0, 2); font { pixelSize: 13; bold: true } color: parent.min < t.now ? Theme.dim : Theme.fg }
            }
        }
        // the line under the tape ends where the battery does
        Item {
            id: power
            readonly property bool charging: t.sh?.charging ?? false
            readonly property real secs: charging ? t.sh?.bat?.timeToFull ?? 0 : t.sh?.bat?.timeToEmpty ?? 0
            readonly property int end: t.now + Math.round(secs / 60)
            readonly property bool known: secs > 60
            readonly property real from: Math.max(sideL.width + 20, t.px(t.now))
            readonly property real to: Math.min(t.w - sideR.width - 26, t.px(end))
            visible: known
            Rectangle { x: power.from; y: 39; width: Math.max(0, power.to - power.from); height: 3; radius: 1.5; color: power.charging ? Theme.dim : t.sh?.charge <= 20 ? Theme.warn : Theme.accent }
        }
        component Mark: Item {
            id: mk
            property int min; property string glyph; property string word
            x: t.px(min); opacity: t.face(min) * t.seen(x + 40); visible: opacity > .02 && Math.abs(x - t.w / 2) > lens.width / 2 + 10
            Rectangle { x: -10; y: 12; width: ml.width + 30; height: 22; radius: 11; color: Theme.bg }
            Glyph { x: -5; y: 15; size: 16; name: mk.glyph; color: Theme.accent }
            Label { id: ml; x: 15; y: 14; text: mk.word; font.pixelSize: 13 }
        }
        Mark { visible: power.known && opacity > .02 && x > t.w / 2 + lens.width / 2 + 10; min: power.end; glyph: power.charging ? "bolt" : "bat"; word: (power.charging ? "Full " : "Empty ") + t.clockOf(power.end) }
        Mark { readonly property var sun: t.sunset(); visible: sun !== null && opacity > .02 && Math.abs(x - t.w / 2) > lens.width / 2 + 10; min: sun ?? 0; glyph: "set"; word: "Sunset" }
        // pins
        Item {
            id: pins
            readonly property var list: (t.sh?.notes ?? []).map(n => ({ n, at: t.sh.stamps[n.id] ?? t.now })).sort((a, b) => a.at - b.at)
            function near(min) { return list.some(p => Math.abs(p.at - min) < 8) }
            Repeater {
                model: pins.list.filter((p, i) => i === pins.list.length - 1 || pins.list[i + 1].at - p.at >= 6)        // close ones share a pin
                Item {
                    id: pin
                    required property var modelData
                    readonly property real f: t.face(modelData.at)
                    x: t.px(modelData.at); y: 22; opacity: f * t.seen(x); visible: opacity > .05
                    Rectangle { width: 22 * pin.f; height: 22; radius: 11; x: -width / 2; y: -11; color: Theme.accent
                        Glyph { anchors.centerIn: parent; size: 12; pen: 2.6; name: /shot/i.test(pin.modelData.n.appName) ? "camera" : pin.modelData.n.hints["category"]?.startsWith("im") ? "chat" : "bell"; color: Theme.ink } }
                    Press { id: pp; x: -13; y: -18; width: 26; height: 36; onTapped: t.sh.show("settings"); onMenu: pin.modelData.n.dismiss(); onTurned: s => t.turn(s) }
                    Rectangle { visible: pp.containsMouse && t.view !== "open"; x: Math.max(-width / 2, 10 - pin.x); y: 28; width: tip.width + 20; height: 26; radius: 10; color: Theme.raised; Label { id: tip; x: 10; y: 4; font.pixelSize: 14; width: Math.min(implicitWidth, 300); text: pin.modelData.n.summary || pin.modelData.n.appName } }
                }
            }
        }
    }

    // --- sides
    Row {
        id: sideL
        x: 12; height: 44; spacing: 3; visible: !t.lone
        Repeater {
            model: t.sh?.spaces ?? 4
            Item {
                id: sp
                required property int index
                readonly property bool here: index + 1 === t.sh?.ws
                width: 27; height: 44
                Rectangle { anchors.centerIn: parent; width: 27; height: 27; radius: 9; color: Theme.raised; opacity: sp.here ? 1 : spp.containsMouse ? .6 : 0; Behavior on opacity { NumberAnimation { duration: 160 } } }
                Label { anchors.centerIn: parent; text: sp.index + 1; font.bold: true; color: sp.here ? Theme.accent : t.sh?.usedSpaces.includes(sp.index + 1) ? Theme.dim : Theme.faint }
                Press { id: spp; anchors.fill: parent; onTapped: t.sh.goto(sp.index + 1); onTurned: s => t.sh.turnSpace(s) }
            }
        }
    }
    component Spot: Item {
        id: s
        property string glyph; property string text; property bool faint: false; property bool hot: false
        signal tapped()
        signal menu()
        implicitWidth: (s.text ? 24 + sl.implicitWidth : 18) + 12; height: 44
        Rectangle { anchors.centerIn: parent; width: parent.width; height: 28; radius: 10; color: Theme.raised; opacity: spm.containsMouse ? 1 : 0 }
        Glyph { x: 6; anchors.verticalCenter: parent.verticalCenter; name: s.glyph; size: 17; color: s.hot ? Theme.warn : s.faint ? Theme.faint : Theme.fg }
        Label { id: sl; visible: s.text !== ""; x: 29; anchors.verticalCenter: parent.verticalCenter; text: s.text }
        Press { id: spm; anchors.fill: parent; onTapped: s.tapped(); onMenu: s.menu(); onTurned: n => t.sh.turnVolume(n) }
    }
    Row {
        id: sideR
        x: t.w - width - 12; height: 44; spacing: 1; visible: !t.lone
        Spot { visible: t.sh?.recording ?? false; glyph: "rec"; hot: true; onTapped: t.sh.tool("rec") }
        Spot { visible: !!t.sh?.player?.isPlaying; glyph: "pause"; onTapped: t.sh.player.togglePlaying(); onMenu: t.sh.player.next() }
        Spot { visible: t.sh?.silent ?? false; glyph: "belloff"; onTapped: t.sh.flip("quiet") }
        Spot { glyph: "find"; onTapped: t.sh.show("apps") }
        Spot { id: s2; glyph: "bt"; faint: !Blue.on; onTapped: t.sh.show("settings"); onMenu: t.sh.menuAt("bt", s2) }
        Spot { id: s3; glyph: "wifi"; faint: !t.sh?.wifiName; onTapped: t.sh.show("settings"); onMenu: t.sh.menuAt("wifi", s3) }
        Spot { glyph: t.sh?.charging ? "bolt" : "bat"; text: (t.sh?.charge ?? 0) + "%"; hot: !!t.sh && !t.sh.charging && t.sh.charge <= 20; onTapped: t.sh.show("settings") }
        Spot { glyph: "off"; onTapped: t.sh.show("power") }
    }

    // --- the lens: now, the time you turned to, a level, or a message
    Rectangle {
        id: lens
        readonly property string kind: t.view === "osd" ? "osd" : t.view === "note" ? "note" : "time"
        readonly property bool away: kind === "time" && Math.abs(t.off) > 1.5
        property string title; property string body; property string pic
        readonly property var now: t.sh?.toast ?? null
        onNowChanged: if (now) { title = now.summary || now.appName; body = t.sh.toastText; pic = t.sh.toastPic }
        readonly property real want: kind === "osd" ? 330 : kind === "note" ? Math.min(t.w - 560, Math.max(260, line.implicitWidth + 44)) : 122
        width: want; height: 60; y: -11; x: t.w / 2 - width / 2; radius: 13; clip: true; visible: !t.lone || kind !== "time"
        color: away ? Theme.raised : Theme.accent
        Behavior on width { NumberAnimation { duration: 360; easing.type: Easing.BezierSpline; easing.bezierCurve: lens.kind === "time" ? Theme.settle : Theme.spring } }
        Behavior on color { ColorAnimation { duration: 160 } }
        readonly property color ink: away ? Theme.fg : Theme.ink
        Item {
            y: 11; width: parent.width; height: 49
            Num { visible: lens.kind === "time"; anchors.centerIn: parent; text: lens.away ? t.clockOf(t.now + t.off) : t.sh?.time ?? ""; size: 23; pen: 4; color: lens.ink }
            Item { visible: lens.kind === "osd"; anchors.centerIn: parent; width: 290; height: 30
                Glyph { y: 5; size: 20; name: t.sh?.levelGlyph ?? "vol"; color: Theme.ink }
                Rectangle { x: 36; y: 11; width: 190; height: 8; radius: 4; color: Qt.alpha(Theme.ink, .25); Rectangle { height: 8; radius: 4; color: Theme.ink; width: parent.width * Math.min(1, t.sh?.level ?? 0); Behavior on width { NumberAnimation { duration: 120 } } } }
                Num { x: 290 - width; y: 6; text: Math.round((t.sh?.level ?? 0) * 100); size: 18; pen: 4.2; color: Theme.ink } }
            Row { id: line; visible: lens.kind === "note"; x: 22; anchors.verticalCenter: parent.verticalCenter; spacing: 12
                Image { width: 20; height: 20; visible: status === Image.Ready; source: lens.pic; sourceSize: Qt.size(40, 40); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                Label { id: l1; text: lens.title; font.bold: true; color: Theme.ink; width: Math.min(implicitWidth, 220) }
                Label { visible: text !== ""; text: lens.body; color: Theme.ink; width: Math.min(implicitWidth, t.w - 560 - l1.width - 90) } }
            Press { anchors.fill: parent; silent: true
                onTapped: { Sfx.play("tap"); lens.kind === "note" ? t.sh.tapToast(false) : t.sh.show("settings") }
                onMenu: lens.kind === "note" ? t.sh.tapToast(true) : t.sh.show("notes")
                onTurned: s => lens.kind === "osd" ? t.sh.turnVolume(s) : t.turn(s) }
        }
    }

    // --- unrolled
    Loader {
        active: t.view === "open" || t.tall > 60; y: 44; width: parent.width; height: Math.max(0, t.tall - 46); clip: true
        opacity: Math.max(0, Math.min(1, (t.tall - 140) / 160)); enabled: t.view === "open"
        sourceComponent: Item {
            id: big
            Component.onCompleted: { t.sh.readBright(); t.sh.readBt() }
            readonly property real space: t.w - 470               // left of the controls
            // newest first choose their place; three rows, nothing overlaps
            readonly property var placed: {
                const out = [], rows = [[], [], []]
                for (const p of pins.list.slice().reverse()) {
                    const x = Math.max(18, Math.min(space - 206, t.px(p.at) - 98))
                    if (Math.abs(t.angle(p.at)) > 1.5) continue
                    const y = rows.findIndex(r => r.every(o => Math.abs(o - x) > 204))
                    if (y < 0) continue
                    rows[y].push(x); out.push({ n: p.n, x, y, at: p.at })
                }
                return out
            }
            Repeater {
                model: big.placed
                Item {
                    id: cd
                    required property var modelData
                    readonly property real stem: Math.max(x + 14, Math.min(x + 182, t.px(modelData.at)))
                    x: modelData.x; y: 20 + modelData.y * 70; width: 196; height: 60; z: -modelData.y
                    Rectangle { x: cd.stem - cd.x; y: -cd.y; width: 1.5; height: cd.y + 4; color: Theme.accent; opacity: .8 }
                    Rectangle { anchors.fill: parent; radius: 12; color: cm.containsMouse ? Theme.faint : Theme.raised }
                    Label { x: 12; y: 9; width: 172; text: cd.modelData.n.summary || cd.modelData.n.appName; font { bold: true; pixelSize: 14 } }
                    Label { x: 12; y: 31; width: 172; text: (cd.modelData.n.body ?? "").replace(/<[^>]*>/g, "").replace(/\s+/g, " "); color: Theme.dim; font.pixelSize: 14 }
                    Press { id: cm; anchors.fill: parent; onTapped: t.sh.tapNote(cd.modelData.n, false); onMenu: cd.modelData.n.dismiss() }
                }
            }
            Label { visible: !pins.list.length; x: 24; y: 32; color: Theme.dim; text: "No notifications. New ones get a pin at the time they come." }
            Entry { x: 14; y: 232; width: 230; glyph: "bell"; text: "All notifications"; visible: pins.list.length > 0; onClicked: t.sh.show("notes") }
            Pill { x: 254; y: 237; visible: pins.list.length > 0; text: "Clear all"; color: Theme.raised; onTapped: t.sh.clearNotes() }
            Label { x: 26; y: 284; text: t.sh.longDay + ".  " + t.sh.batteryText; color: Theme.dim; font.pixelSize: 14; width: big.space - 40 }
            Media { x: 380; y: 228; width: Math.min(380, big.space - 390); visible: !!t.sh.player; player: t.sh.player }
            Item {
                x: t.w - 446; y: 14; width: 420
                Level { glyph: t.sh.muted ? "mute" : "vol"; value: t.sh.muted ? 0 : t.sh.volume; word: t.sh.muted ? "Muted" : ""; onMoved: n => t.sh.setLevel("vol", n); onGlyphClicked: t.sh.toggleMute() }
                Level { y: 42; glyph: "sun"; value: t.sh.bright; onMoved: n => t.sh.setLevel("bright", n) }
                Repeater { model: 4; Quick { required property int index; sh: t.sh; item: t.sh.quick[index]; x: 31 + index * 105; y: 90 } }
                Modes { y: 170; width: 420 }
                Repeater { model: 6; Tool { required property int index; readonly property var tool: t.sh.tools[index]; width: 70; x: index * 70; y: 214; glyph: tool.glyph; text: tool.text; hot: tool.hot ?? false; onTapped: t.sh.use(tool.k) } }
            }
        }
    }

    // Minutes since 1970 of the next or last sunset near now, or null. "place": "latitude,longitude" in ~/.config/island/settings.json
    function sunset() {
        const p = (Theme.saved.place || "").split(",").map(parseFloat)
        if (p.length !== 2 || p.some(isNaN) || Math.abs(p[0]) > 66 || Math.abs(p[1]) > 180) return null
        const rad = Math.PI / 180, dayNo = Math.floor((now + zone) / 1440), n = dayNo - 10957 + .0008 - p[1] / 360        // days since 1 Jan 2000
        const M = (357.5291 + .98560028 * n) % 360, C = 1.9148 * Math.sin(M * rad) + .02 * Math.sin(2 * M * rad), L = (M + C + 282.9372) % 360
        const noon = n + .0053 * Math.sin(M * rad) - .0069 * Math.sin(2 * L * rad), dec = Math.asin(Math.sin(L * rad) * Math.sin(23.44 * rad))
        const H = Math.acos((Math.sin(-.833 * rad) - Math.sin(p[0] * rad) * Math.sin(dec)) / (Math.cos(p[0] * rad) * Math.cos(dec))) / rad
        return Math.round((noon + H / 360 + 10957 + .5) * 1440)
    }
}
