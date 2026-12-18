import QtQuick
// Turns a list of objects into a model of their keys (role id_) that only moves, adds and removes what really changed,
// so rows keep their state (a half typed password) when the list is refreshed.
ListModel {
    id: m
    property var source: []
    property string key: "name"
    onSourceChanged: sync()
    Component.onCompleted: sync()
    function sync() {
        const want = source ?? [], names = want.map(e => e[key])
        for (let i = count - 1; i >= 0; i--) if (!names.includes(get(i).id_)) remove(i)
        want.forEach((e, i) => {
            let at = -1
            for (let j = i; j < count; j++) if (get(j).id_ === names[i]) { at = j; break }
            if (at < 0) insert(i, { id_: names[i] })
            else if (at !== i) move(at, i, 1)
        })
    }
}
