import QtQuick
import QtQuick.Shapes
// An ember in an eye socket. It drifts towards "aim" and blinks now and then.
Item {
    id: e
    property real k: 1
    property point aim: Qt.point(0, 0)      // where to look, in the scene
    property bool lit: false
    property color tint: "#ffffff"
    property real flare: 0                  // 0..1 extra glow
    property real reach: 13
    width: 0; height: 0
    opacity: 0
    readonly property real dx: aim.x - x
    readonly property real dy: aim.y - y
    readonly property real d: Math.max(1, Math.sqrt(dx * dx + dy * dy))
    readonly property real pull: Math.min(1, d / (260 * k))
    Item {
        id: core
        x: e.dx / e.d * e.reach * e.k * e.pull; y: e.dy / e.d * e.reach * 0.7 * e.k * e.pull
        Behavior on x { SmoothedAnimation { velocity: -1; duration: 180 } }
        Behavior on y { SmoothedAnimation { velocity: -1; duration: 180 } }
        transform: Scale { id: lid; yScale: 1 }
        Shape {
            id: glow
            readonly property real r: 52 * e.k * (1 + e.flare * 1.6)
            x: -r; y: -r; width: 2 * r; height: 2 * r
            ShapePath {
                strokeWidth: -1
                fillGradient: RadialGradient {
                    centerX: glow.r; centerY: glow.r; centerRadius: glow.r; focalX: glow.r; focalY: glow.r
                    GradientStop { position: 0; color: Qt.rgba(e.tint.r, e.tint.g, e.tint.b, 0.75) }
                    GradientStop { position: 0.22; color: Qt.rgba(e.tint.r, e.tint.g, e.tint.b, 0.28) }
                    GradientStop { position: 1; color: Qt.rgba(e.tint.r, e.tint.g, e.tint.b, 0) }
                }
                PathRectangle { width: 2 * glow.r; height: 2 * glow.r }
            }
        }
        Rectangle { readonly property real r: 6.5 * e.k * (1 + e.flare * 0.5); x: -r; y: -r; width: 2 * r; height: 2 * r; radius: r; color: e.tint }
    }
    states: State { name: "on"; when: e.lit; PropertyChanges { e.opacity: 1 } }
    transitions: [
        Transition { to: "on"; SequentialAnimation { // catches fire
            NumberAnimation { target: e; property: "opacity"; to: 0.5; duration: 70 } NumberAnimation { target: e; property: "opacity"; to: 0.08; duration: 90 }
            NumberAnimation { target: e; property: "opacity"; to: 0.75; duration: 60 } NumberAnimation { target: e; property: "opacity"; to: 0.3; duration: 110 }
            NumberAnimation { target: e; property: "opacity"; to: 1; duration: 260 } } },
        Transition { from: "on"; NumberAnimation { target: e; property: "opacity"; duration: 500; easing.type: Easing.InOutSine } }
    ]
    function blink() { if (lit) shut.restart() }
    SequentialAnimation { id: shut; NumberAnimation { target: lid; property: "yScale"; to: 0.05; duration: 70 } NumberAnimation { target: lid; property: "yScale"; to: 1; duration: 120 } }
}
