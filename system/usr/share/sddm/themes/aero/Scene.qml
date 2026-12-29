import QtQuick
import QtQuick.Shapes
// What the login, startup and lock screens share: bubbles, and in the middle a glass card (or a loading orb while starting up).
Item {
    id: scene
    property bool awake: false
    property bool art: true
    property bool wrong: false
    property int typed: 0
    property real progress: -1               // 0..1: the loading orb in place of the card
    property point pointer: Qt.point(cx, cy)
    property real drawn: 0
    property date now: new Date()
    property string who: ""
    property url face: ""
    readonly property real k: Math.min(width / 1920, height / 1080)
    readonly property real cx: width / 2
    readonly property real cy: height * 0.47
    readonly property alias card: card
    property real flare: 0
    property real burst: 0
    signal finished()
    function arrive(ms) { draw.duration = ms; draw.restart() }
    function pulse() { beat.restart() }
    function deny() { wrong = true; shake.restart(); calm.restart() }
    function leave() { away.restart() }
    onTypedChanged: pulse()
    Look { id: look }
    readonly property var pal: look.pal
    NumberAnimation { id: draw; target: scene; property: "drawn"; from: 0; to: 1; easing.type: Easing.OutCubic }
    SequentialAnimation { id: beat; NumberAnimation { target: scene; property: "flare"; to: 0.6; duration: 60 } NumberAnimation { target: scene; property: "flare"; to: 0; duration: 380; easing.type: Easing.OutCubic } }
    SequentialAnimation { id: shake; loops: 3; NumberAnimation { target: rig; property: "x"; to: -10 * scene.k; duration: 40 } NumberAnimation { target: rig; property: "x"; to: 10 * scene.k; duration: 60 } NumberAnimation { target: rig; property: "x"; to: 0; duration: 40 } }
    Timer { id: calm; interval: 1600; onTriggered: scene.wrong = false }
    SequentialAnimation { id: away
        NumberAnimation { target: scene; property: "burst"; to: 1; duration: 420; easing.type: Easing.InOutCubic }
        ScriptAction { script: scene.finished() } }
    Timer { interval: 1000; repeat: true; running: scene.visible; triggeredOnStart: true; onTriggered: scene.now = new Date() }

    Rectangle { anchors.fill: parent; color: look.night ? "#04081a" : "#0b2a55"; opacity: scene.awake ? (look.night ? 0.34 : 0.16) : 0; Behavior on opacity { NumberAnimation { duration: 600 } } }
    Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 300 * scene.k; gradient: Gradient { GradientStop { position: 0; color: "#00001428" } GradientStop { position: 1; color: "#90001428" } } }

    Repeater { // rising bubbles
        model: 9
        Item {
            id: bub
            required property int index
            readonly property real s: (26 + (index * 37) % 58) * scene.k
            width: s; height: s
            x: scene.width * ((index * 0.137 + 0.06) % 1) + Math.sin(rise * 9 + index) * 22 * scene.k
            y: scene.height * (1.08 - rise * 1.25)
            property real rise: 0
            NumberAnimation on rise { from: 0; to: 1; duration: 15000 + (bub.index * 2311) % 9000; loops: Animation.Infinite }
            opacity: 0.75 * (1 - scene.burst)
            Rectangle { anchors.fill: parent; radius: width / 2; color: "#16ffffff"; border { width: Math.max(1, 1.5 * scene.k); color: "#90ffffff" } }
            Rectangle { x: parent.width * 0.2; y: parent.height * 0.16; width: parent.width * 0.28; height: parent.height * 0.16; radius: height / 2; rotation: -32; color: "#c0ffffff" }
        }
    }

    Item {
        id: rig
        width: parent.width; height: parent.height
        opacity: scene.drawn * (1 - scene.burst)
        Item { // the card
            id: card
            visible: scene.progress < 0
            width: 460 * scene.k; height: 372 * scene.k
            x: scene.cx - width / 2; y: scene.cy - height / 2 + (1 - scene.drawn) * 26 * scene.k
            scale: 1 + scene.burst * 0.12
            opacity: scene.awake ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 380 } }
            Rectangle { anchors { fill: parent; margins: -5 * scene.k; topMargin: 2 * scene.k; bottomMargin: -12 * scene.k } radius: 34 * scene.k; color: "#38001024" }
            Rectangle {
                anchors.fill: parent; radius: 28 * scene.k; antialiasing: true
                border { width: Math.max(1, 1.5 * scene.k); color: scene.wrong ? scene.pal.bad : look.night ? scene.pal.cardBorder : "#d0ffffff" }
                gradient: Gradient {
                    GradientStop { position: 0; color: look.night ? Qt.alpha(scene.pal.card0, 0.80) : "#c4ffffff" }
                    GradientStop { position: 0.47; color: look.night ? Qt.alpha(scene.pal.card1, 0.72) : "#90f0f7ff" }
                    GradientStop { position: 0.53; color: look.night ? Qt.alpha(scene.pal.card2, 0.72) : "#78d3e8fb" }
                    GradientStop { position: 1; color: look.night ? Qt.alpha(scene.pal.card3, 0.80) : "#a0eaf4ff" }
                }
                Rectangle { x: 26 * scene.k; y: 1.5; width: parent.width - 52 * scene.k; height: 1.5; color: look.night ? scene.pal.sheen : "#ffffff" }
            }
            Rectangle { // picture in a glowing ring
                id: ring
                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 32 * scene.k }
                width: 136 * scene.k; height: width; radius: width / 2; color: "transparent"
                border { width: (4 + 3 * scene.flare) * scene.k; color: scene.wrong ? scene.pal.bad : scene.pal.glow }
                Rectangle { anchors { fill: parent; margins: -7 * scene.k } radius: width / 2; color: "transparent"; border { width: 7 * scene.k; color: Qt.alpha(scene.pal.glow, 0.22 + 0.4 * scene.flare) } }
                Gel { anchors { fill: parent; margins: 6 * scene.k } radius: width / 2; a: scene.pal.fill0; b: scene.pal.fill1; c: scene.pal.fill2; d: scene.pal.fill1; shine: pic.status === Image.Ready ? 0 : 0.5
                    HT { anchors.centerIn: parent; visible: pic.status !== Image.Ready; px: 62 * scene.k; font.family: "Michroma"; text: scene.who.charAt(0).toUpperCase() } }
                Image { id: pic; anchors { fill: parent; margins: 6 * scene.k } source: scene.face; sourceSize: Qt.size(256, 256); visible: false; fillMode: Image.PreserveAspectCrop }
                Shape { // the picture cut to a circle
                    id: cut
                    visible: pic.status === Image.Ready
                    anchors { fill: parent; margins: 6 * scene.k } preferredRendererType: Shape.CurveRenderer
                    ShapePath { strokeWidth: -1; fillItem: pic; PathAngleArc { centerX: cut.width / 2; centerY: centerX; radiusX: centerX; radiusY: centerX; startAngle: 0; sweepAngle: 360 } }
                }
                Rectangle { anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 10 * scene.k } width: parent.width * 0.62; height: parent.height * 0.34; radius: height / 2; gradient: Gradient { GradientStop { position: 0; color: "#80ffffff" } GradientStop { position: 1; color: "#00ffffff" } } }
            }
            HT { anchors { horizontalCenter: parent.horizontalCenter; top: ring.bottom; topMargin: 16 * scene.k } width: Math.min(implicitWidth, parent.width - 40 * scene.k); elide: Text.ElideRight; px: 31 * scene.k; font.weight: Font.DemiBold; style: Text.Normal; color: scene.pal.ink; text: scene.who }
        }
        Item { // the loading orb
            visible: scene.progress >= 0
            x: scene.cx - width / 2; y: scene.cy - height / 2
            width: 250 * scene.k; height: width
            scale: (0.85 + 0.15 * scene.drawn) * (1 + 0.04 * scene.flare)
            Rectangle { anchors { fill: parent; margins: -14 * scene.k } radius: width / 2; color: "transparent"; border { width: 14 * scene.k; color: Qt.alpha(scene.pal.glow, 0.16 + 0.3 * scene.flare) } }
            Gel { anchors { fill: parent; margins: 34 * scene.k } radius: width / 2; a: scene.pal.fill0; b: scene.pal.fill1; c: scene.pal.fill2; d: scene.pal.fill1; shine: 0.7; border { width: 2 * scene.k; color: "#e0ffffff" }
                HT { anchors.centerIn: parent; anchors.verticalCenterOffset: -2 * scene.k; px: 92 * scene.k; font.family: "Michroma"; text: "\u25E2" } }
            Shape {
                anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: "#50ffffff"; strokeWidth: 12 * scene.k; fillColor: "transparent"; PathAngleArc { centerX: 125 * scene.k; centerY: centerX; radiusX: 114 * scene.k; radiusY: radiusX; startAngle: 0; sweepAngle: 360 } }
                ShapePath { strokeColor: "#ffffff"; strokeWidth: 9 * scene.k; capStyle: ShapePath.RoundCap; fillColor: "transparent"; PathAngleArc { centerX: 125 * scene.k; centerY: centerX; radiusX: 114 * scene.k; radiusY: radiusX; startAngle: -90; sweepAngle: Math.max(1, 360 * scene.progress) } }
                ShapePath { strokeColor: scene.pal.glow; strokeWidth: 5 * scene.k; capStyle: ShapePath.RoundCap; fillColor: "transparent"; PathAngleArc { centerX: 125 * scene.k; centerY: centerX; radiusX: 114 * scene.k; radiusY: radiusX; startAngle: -90; sweepAngle: Math.max(1, 360 * scene.progress) } }
            }
        }
    }
    Rectangle { anchors.fill: parent; color: "#ffffff"; opacity: scene.progress < 0 ? scene.burst * 0.5 : 0 }
}
