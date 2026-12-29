import QtQuick
import QtQuick.Shapes
// The part the login, loading and lock screens share, drawn to fit the skull wallpaper: the halo becomes a clock
// (seconds as ticks, minutes as an arc, the hour as a marker), and the eyes wake up.
// Positions are fractions of the 16:9 artwork, which fills the screen and is cropped like the wallpaper.
Item {
    id: scene
    property bool awake: false               // someone is here: eyes on, surroundings darker
    property bool art: true                  // the skull is really behind us
    property bool wrong: false
    property int typed: 0
    property real progress: -1               // 0..1: loading ring in place of the clock
    property point pointer: Qt.point(cx, cy + 330 * k)
    property real drawn: 0                   // 0..1: how much of the dial has appeared
    property date now: new Date()
    readonly property real k: Math.max(width / 1920, height / 1080)
    readonly property real cx: width / 2
    readonly property real cy: height / 2 + (0.4648 - 0.5) * 1080 * k
    readonly property color ink: wrong ? "#ff4a4a" : "#f2f2f2"
    property real flare: 0
    property real burst: 0                   // 0..1 when let in
    signal finished()
    function arrive(ms) { draw.duration = ms; draw.restart() }
    function pulse() { beat.restart() }
    function deny() { wrong = true; shake.restart(); calm.restart() }
    function leave() { away.restart() }
    onTypedChanged: pulse()
    NumberAnimation { id: draw; target: scene; property: "drawn"; from: 0; to: 1; easing.type: Easing.InOutCubic }
    SequentialAnimation { id: beat; NumberAnimation { target: scene; property: "flare"; to: 0.4; duration: 50 } NumberAnimation { target: scene; property: "flare"; to: 0; duration: 320; easing.type: Easing.OutCubic } }
    SequentialAnimation { id: shake; loops: 3; NumberAnimation { target: rig; property: "x"; to: -9 * scene.k; duration: 40 } NumberAnimation { target: rig; property: "x"; to: 9 * scene.k; duration: 60 } NumberAnimation { target: rig; property: "x"; to: 0; duration: 40 } }
    Timer { id: calm; interval: 1600; onTriggered: scene.wrong = false }
    SequentialAnimation { id: away
        ParallelAnimation { NumberAnimation { target: scene; property: "burst"; to: 1; duration: 420; easing.type: Easing.InCubic } NumberAnimation { target: scene; property: "flare"; to: 1; duration: 260 } }
        ScriptAction { script: scene.finished() } }
    Timer { interval: 1000; repeat: true; running: scene.visible; triggeredOnStart: true; onTriggered: scene.now = new Date() }

    // dark everywhere but the skull
    Shape {
        anchors.fill: parent
        opacity: scene.awake ? 1 : 0.72
        Behavior on opacity { NumberAnimation { duration: 700; easing.type: Easing.InOutSine } }
        ShapePath {
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: scene.cx; centerY: scene.cy; focalX: scene.cx; focalY: scene.cy; centerRadius: 1120 * scene.k
                GradientStop { position: 0; color: "#00000000" }
                GradientStop { position: 0.33; color: "#10000000" }
                GradientStop { position: 0.46; color: "#90000000" }
                GradientStop { position: 0.75; color: "#cc000000" }
                GradientStop { position: 1; color: "#ee000000" }
            }
            PathRectangle { width: scene.width; height: scene.height }
        }
    }
    Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 330 * scene.k; gradient: Gradient { GradientStop { position: 0; color: "#00000000" } GradientStop { position: 1; color: "#d8000000" } } }

    Item {
        id: rig
        width: parent.width; height: parent.height
        Item {
            id: dial
            x: scene.cx; y: scene.cy
            scale: 1 + scene.flare * 0.012 + scene.burst * 0.35
            opacity: 1 - scene.burst
            transformOrigin: Item.TopLeft
            readonly property int sec: scene.now.getSeconds()
            readonly property real min: scene.now.getMinutes() + sec / 60
            readonly property real hour: scene.now.getHours() % 12 + min / 60
            Repeater {
                model: 60
                Item {
                    id: tk
                    required property int index
                    readonly property bool big: index % 5 === 0
                    readonly property bool on: scene.progress >= 0 ? index < scene.progress * 60 : index <= dial.sec
                    rotation: index * 6
                    visible: index < scene.drawn * 60
                    Rectangle {
                        width: (tk.big ? 3 : 2) * scene.k; height: (tk.big ? 22 : 12) * scene.k
                        x: -width / 2; y: -446 * scene.k - (tk.big ? 5 * scene.k : 0)
                        antialiasing: true
                        color: scene.ink
                        opacity: tk.on ? 0.95 : 0.24
                        Behavior on opacity { NumberAnimation { duration: 260 } }
                        Behavior on color { ColorAnimation { duration: 160 } }
                    }
                }
            }
            Shape { // rim and minute arc
                preferredRendererType: Shape.CurveRenderer
                opacity: Math.max(0, scene.drawn * 3 - 2)
                ShapePath { strokeColor: "#38f2f2f2"; strokeWidth: 1; fillColor: "transparent"; PathAngleArc { radiusX: 464 * scene.k; radiusY: radiusX; startAngle: 0; sweepAngle: 360 } }
                ShapePath { strokeColor: scene.ink; strokeWidth: 2.5 * scene.k; capStyle: ShapePath.FlatCap; fillColor: "transparent"; PathAngleArc { radiusX: 464 * scene.k; radiusY: radiusX; startAngle: -90; sweepAngle: scene.progress >= 0 ? scene.progress * 360 : dial.min * 6 } }
                ShapePath { strokeColor: Qt.rgba(scene.ink.r, scene.ink.g, scene.ink.b, (scene.awake ? 0.1 : 0.03) + scene.flare * 0.3); strokeWidth: 26 * scene.k; fillColor: "transparent"; PathAngleArc { radiusX: 398 * scene.k; radiusY: radiusX; startAngle: 0; sweepAngle: 360 } }
            }
            Item { visible: scene.drawn === 1; rotation: scene.progress >= 0 ? scene.progress * 360 : dial.min * 6; Rectangle { width: 9 * scene.k; height: width; x: -width / 2; y: -464 * scene.k - height / 2; rotation: 45; antialiasing: true; color: scene.ink } }
            Item { visible: scene.drawn === 1 && scene.progress < 0; rotation: dial.hour * 30
                Shape { y: -484 * scene.k; preferredRendererType: Shape.CurveRenderer; ShapePath { strokeWidth: -1; fillColor: scene.ink; startX: -8 * scene.k; startY: -8 * scene.k; PathLine { x: 8 * scene.k; y: -8 * scene.k } PathLine { x: 0; y: 9 * scene.k } PathLine { x: -8 * scene.k; y: -8 * scene.k } } } }
        }
        Eye { id: l; k: scene.k; x: scene.cx - 80 * scene.k; y: scene.cy + 80 * scene.k; aim: scene.pointer; lit: scene.awake && scene.art; tint: scene.wrong ? "#ff3030" : "#ffffff"; flare: scene.flare }
        Eye { id: r; k: scene.k; x: scene.cx + 86 * scene.k; y: scene.cy + 84 * scene.k; aim: scene.pointer; lit: l.lit; tint: l.tint; flare: scene.flare }
        Timer { running: l.lit; repeat: true; interval: 3400; onTriggered: { l.blink(); r.blink(); interval = 2200 + Math.random() * 4200 } }
    }
}
