import QtQuick
// One swimmer. Sea.qml moves it.
Item {
    id: f
    property string kind: "clown"            // clown, tang, lemon, neon, jelly
    property real size: 120
    property real deep: 0                    // 0 near the glass .. 1 far away
    property real turn: 1                    // -1 looks left, 1 looks right
    property real phase: 0
    property real beat: 1
    property color water: "#1446c2"
    property color tint: "#6fd3ff"
    property real tintBy: 0
    property bool plain: false               // no shaders on this screen
    // where it is and wants to go; plain values, stepped by the sea
    property var m: ({ vx: 1, vy: 0, dir: 1, want: 0.5, pace: 1, hop: 0 })
    readonly property bool jelly: kind === "jelly"
    width: size; height: size * (kind === "neon" ? 72 / 168 : kind === "lemon" ? 176 / 256 : jelly ? 330 / 256 : 168 / 256)
    transform: [ Scale { origin.x: f.width / 2; xScale: f.jelly ? 1 : Math.abs(f.turn) < 0.12 ? (f.turn < 0 ? -0.12 : 0.12) : f.turn }, Translate { x: -f.width / 2; y: -f.height / 2 } ]
    Image { id: pic; anchors.fill: parent; source: f.kind + ".png"; visible: f.plain; smooth: true; mipmap: true; opacity: 1 - f.deep * 0.4 }
    ShaderEffect {
        anchors.fill: parent; visible: !f.plain
        property variant source: pic
        property real phase: f.phase
        property real beat: f.beat
        property real haze: f.deep * 0.55
        property color water: f.water
        property color tint: Qt.alpha(f.tint, f.tintBy)
        fragmentShader: f.jelly ? "jelly.frag.qsb" : "fish.frag.qsb"
    }
}
