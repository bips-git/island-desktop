import QtQuick
// A point of light. It is added to what is behind it.
ShaderEffect {
    property color tint: "#fff3e0"
    property real core: 40                // how small the bright middle is
    property real haze: 7                 // how fast the light around it fades
    blending: true; fragmentShader: "glow.frag.qsb"
}
