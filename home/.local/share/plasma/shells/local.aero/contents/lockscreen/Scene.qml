import QtQuick
import QtQuick.Shapes
// What the login, startup and lock screens share: the aquarium, the big clock standing in it, and a glass card (or a loading bubble while starting up).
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
    readonly property real cy: height * 0.52
    property bool flood: false               // leaving: the water rises over everything (login) instead of running out (lock)
    property bool clock: progress < 0
    property real rest: 1                    // how visible the clock is while nobody is here
    readonly property alias sea: sea
    function feed(x, y) { sea.feed(x, y) }
    readonly property alias card: card
    property real flare: 0
    property real burst: 0
    signal finished()
    function arrive(ms) { draw.duration = ms; draw.restart() }
    function pulse() { beat.restart() }
    function deny() { wrong = true; shake.restart(); calm.restart(); sea.scare(cx, cy) }
    function leave() { if (flood) { sea.amp = 5; for (let i = 0; i < 6; i++) sea.puff(width * (i + 0.5) / 6, height * (0.8 + Math.random() * 0.2), 8) } else sea.puff(cx, cy + 120 * k, 16); away.restart() }
    property int before: 0
    onTypedChanged: { pulse(); if (typed > before) { feed(cx + (Math.random() - 0.5) * 420 * k, card.y + card.height + 10 * k); sea.puff(cx + (Math.random() - 0.5) * 380 * k, card.y + card.height, 1) } before = typed }
    Look { id: look }
    readonly property var pal: look.pal
    NumberAnimation { id: draw; target: scene; property: "drawn"; from: 0; to: 1; easing.type: Easing.OutCubic }
    SequentialAnimation { id: beat; NumberAnimation { target: scene; property: "flare"; to: 0.6; duration: 60 } NumberAnimation { target: scene; property: "flare"; to: 0; duration: 380; easing.type: Easing.OutCubic } }
    SequentialAnimation { id: shake; loops: 3; NumberAnimation { target: rig; property: "x"; to: -10 * scene.k; duration: 40 } NumberAnimation { target: rig; property: "x"; to: 10 * scene.k; duration: 60 } NumberAnimation { target: rig; property: "x"; to: 0; duration: 40 } }
    Timer { id: calm; interval: 1600; onTriggered: scene.wrong = false }
    SequentialAnimation { id: away
        NumberAnimation { target: scene; property: "burst"; to: 1; duration: scene.flood ? 760 : 560; easing.type: Easing.InOutCubic }
        ScriptAction { script: scene.finished() } }
    Timer { interval: 1000; repeat: true; running: scene.visible; triggeredOnStart: true; onTriggered: scene.now = new Date() }

    // a little shade, so that white letters stay readable on every wallpaper
    Rectangle { anchors.fill: parent; color: look.night ? "#04081a" : "#0b2a55"; opacity: (scene.awake ? (look.night ? 0.30 : 0.14) : 0.04) * (1 - scene.burst); Behavior on opacity { NumberAnimation { duration: 600 } } }

    Item { // the clock. Its feet are in the water.
        id: dial
        visible: scene.clock
        readonly property var en: Qt.locale("en_US")
        property real small: scene.awake ? 1 : 0
        Behavior on small { NumberAnimation { duration: 650; easing.type: Easing.InOutCubic } }
        width: digits.implicitWidth; height: digits.implicitHeight
        x: scene.cx - width / 2
        y: scene.height * (0.475 - 0.325 * small) - height / 2 + Math.sin(sea.t * 0.8) * 5 * scene.k - scene.burst * 160 * scene.k
        scale: 1 - 0.58 * small
        opacity: Math.min(1, scene.drawn * 1.4) * (1 - scene.burst) * (scene.awake ? 1 : scene.rest)
        Behavior on opacity { NumberAnimation { duration: 400 } }
        HT { x: 5 * scene.k; y: 7 * scene.k; px: digits.px; font: digits.font; style: Text.Normal; color: "#40001a3c"; text: digits.text }
        HT { id: digits; px: 340 * scene.k; font { family: "Exo 2"; weight: Font.Bold; letterSpacing: -4 * scene.k } style: Text.Normal; color: "#ffffff"; text: scene.now.toLocaleTimeString(dial.en, "hh:mm") }
        HT { anchors { horizontalCenter: parent.horizontalCenter; bottom: digits.top; bottomMargin: -72 * scene.k } px: (38 + 24 * dial.small) * scene.k; font.weight: Font.DemiBold; text: scene.now.toLocaleDateString(dial.en, "dddd, d MMMM") }
    }
    Sea {
        id: sea
        anchors.fill: parent
        k: scene.k; night: look.night; pal: look.pal; quick: scene.awake || scene.progress >= 0
        pointer: scene.pointer.x === scene.cx && scene.pointer.y === scene.cy ? Qt.point(-1, -1) : scene.pointer
        property real calmLevel: scene.awake ? 0.52 : 0.43
        Behavior on calmLevel { NumberAnimation { duration: 1300; easing.type: Easing.InOutSine } }
        property real fill: Math.min(1, scene.drawn * 1.15)
        level: scene.progress >= 0 ? 1.12 - 0.86 * scene.progress : scene.flood ? calmLevel * (0.25 + 0.75 * fill) + (1.14 - calmLevel) * scene.burst : calmLevel * (0.25 + 0.75 * fill) * (1 - scene.burst) - 0.05 * scene.burst
        opacity: scene.flood || scene.progress >= 0 ? 1 : 1 - Math.max(0, scene.burst - 0.6) * 2.5
    }

    Item {
        id: rig
        width: parent.width; height: parent.height
        opacity: scene.drawn * (1 - scene.burst)
        Item { // the card
            id: card
            visible: scene.progress < 0
            width: 460 * scene.k; height: 372 * scene.k
            x: scene.cx - width / 2; y: scene.cy - height / 2 + (1 - scene.drawn) * 26 * scene.k + Math.sin(sea.t * 0.9) * 5 * scene.k * still
            property real still: scene.typed > 0 ? 0 : 1 // it floats, but holds still while you type
            Behavior on still { NumberAnimation { duration: 500 } }
            scale: 1 + scene.burst * 0.12
            opacity: scene.awake ? 1 : 0
            Behavior on opacity { SequentialAnimation { PauseAnimation { duration: scene.awake ? 260 : 0 } NumberAnimation { duration: 380 } } }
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
            Rectangle { // a big bubble with a fish in it
                anchors { fill: parent; margins: 26 * scene.k } radius: width / 2; border { width: 2 * scene.k; color: "#e0ffffff" }
                gradient: Gradient { GradientStop { position: 0; color: "#60ffffff" } GradientStop { position: 0.5; color: Qt.alpha(scene.pal.sky, 0.25) } GradientStop { position: 1; color: Qt.alpha(scene.pal.blue, 0.55) } }
                Fish { kind: "clown"; size: 138 * scene.k; plain: sea.plain; phase: sea.t * 7; beat: 0.9; turn: Math.max(-1, Math.min(1, Math.cos(sea.t * 0.9) * 4)); rotation: Math.sin(sea.t * 1.8) * 5
                    x: parent.width / 2 + Math.sin(sea.t * 0.9) * 20 * scene.k; y: parent.height / 2 + Math.sin(sea.t * 1.7) * 8 * scene.k }
                Rectangle { x: parent.width * 0.2; y: parent.height * 0.07; width: parent.width * 0.6; height: parent.height * 0.32; radius: height / 2; gradient: Gradient { GradientStop { position: 0; color: "#b0ffffff" } GradientStop { position: 1; color: "#05ffffff" } } }
            }
            Shape {
                anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: "#50ffffff"; strokeWidth: 12 * scene.k; fillColor: "transparent"; PathAngleArc { centerX: 125 * scene.k; centerY: centerX; radiusX: 114 * scene.k; radiusY: radiusX; startAngle: 0; sweepAngle: 360 } }
                ShapePath { strokeColor: "#ffffff"; strokeWidth: 9 * scene.k; capStyle: ShapePath.RoundCap; fillColor: "transparent"; PathAngleArc { centerX: 125 * scene.k; centerY: centerX; radiusX: 114 * scene.k; radiusY: radiusX; startAngle: -90; sweepAngle: Math.max(1, 360 * scene.progress) } }
                ShapePath { strokeColor: scene.pal.glow; strokeWidth: 5 * scene.k; capStyle: ShapePath.RoundCap; fillColor: "transparent"; PathAngleArc { centerX: 125 * scene.k; centerY: centerX; radiusX: 114 * scene.k; radiusY: radiusX; startAngle: -90; sweepAngle: Math.max(1, 360 * scene.progress) } }
            }
        }
    }
    Rectangle { anchors.fill: parent; color: "#ffffff"; opacity: scene.flood ? 0 : scene.progress < 0 ? scene.burst * (1 - scene.burst) * 0.7 : 0 }
}
