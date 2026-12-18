pragma Singleton
import QtQuick
import Quickshell

// Real perspective from plain matrices: no 3D engine, the GPU only draws flat, tilted layers.
Singleton {
    readonly property real eye: 1300          // distance of the viewer
    // Put the middle of a w x h item at (x, y, z) around the point (cx, cy) of its parent; z comes towards you.
    // Children can be Depth items. The third row is zero on purpose: Qt would otherwise clip by depth.
    function place(w, h, x, y, z, yaw, pitch, zoom, cx, cy) {
        const r = Math.PI / 180, c = Math.cos(yaw * r) * zoom, s = Math.sin(yaw * r) * zoom, cp = Math.cos(pitch * r), sp = Math.sin(pitch * r)
        return project([c, s * sp, -s * cp], [0, cp * zoom, sp * zoom], [s, -c * sp, c * cp], [x, y, z], w / 2, h / 2, cx, cy)
    }
    // U, V, N: where the item's right, down and front point; O: where its point (ox, oy) is
    function project(U, V, N, at, ox, oy, cx, cy) {
        const O = at.map((o, i) => o - U[i] * ox - V[i] * oy)
        const wu = -U[2] / eye, wv = -V[2] / eye, wn = -N[2] / eye, wo = 1 - O[2] / eye
        return Qt.matrix4x4(U[0] + cx * wu, V[0] + cx * wv, N[0] + cx * wn, O[0] + cx * wo,
                            U[1] + cy * wu, V[1] + cy * wv, N[1] + cy * wn, O[1] + cy * wo,
                            0, 0, 0, 0, wu, wv, wn, wo)
    }
    function back(w, dz) { return Qt.matrix4x4(-1, 0, 0, w, 0, 1, 0, 0, 0, 0, -1, dz, 0, 0, 0, 1) }    // the other side of a slab
}
