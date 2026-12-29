import QtQuick
import QtQuick.Shapes
// Sits with folded wings; they open with the drawer
Item {
    id: m
    property real open: 0                   // 0..1
    property bool hover: false
    property color ink: "#f2f2f2"
    property real flap: 0
    width: 20; height: 20
    Behavior on open { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 2.2 } }
    SequentialAnimation { running: m.hover && m.open < 0.5; loops: Animation.Infinite; onStopped: m.flap = 0
        NumberAnimation { target: m; property: "flap"; to: 0.35; duration: 110; easing.type: Easing.OutSine } NumberAnimation { target: m; property: "flap"; to: 0; duration: 130; easing.type: Easing.InSine } PauseAnimation { duration: 260 } }
    component Wing: Shape {
        property bool mirrored: false
        preferredRendererType: Shape.CurveRenderer
        width: 20; height: 20
        transform: [
            Rotation { origin.x: 10; origin.y: 9; angle: 12 * (1 - Math.min(1, m.open + m.flap)) },
            Scale { origin.x: 10; xScale: (mirrored ? -1 : 1) * (0.6 + 0.4 * (m.open + m.flap)) }
        ]
        ShapePath { strokeColor: m.ink; strokeWidth: 1.4; joinStyle: ShapePath.RoundJoin; fillColor: Qt.rgba(m.ink.r, m.ink.g, m.ink.b, 0.14 + 0.2 * m.open)
            PathSvg { path: "M10.4 8.6 C12.6 5 17.4 3.8 19 5.2 C19.4 8.4 16.4 11.2 10.5 11 Z M10.5 11 C14 11.2 16.4 12.8 15.2 16 C13 17.2 10.9 14.6 10.4 12.6 Z" } }
        ShapePath { strokeWidth: -1; fillColor: Qt.rgba(m.ink.r, m.ink.g, m.ink.b, Math.min(1, m.open)); PathSvg { path: "M15.4 6.9 A1 1 0 1 1 15.39 6.9 Z" } }
    }
    Wing { mirrored: true }
    Wing { }
    Shape { anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: m.ink; strokeWidth: 2; capStyle: ShapePath.RoundCap; fillColor: "transparent"; PathSvg { path: "M10 7.6 V14.6" } }
        ShapePath { strokeColor: m.ink; strokeWidth: 1.2; capStyle: ShapePath.RoundCap; fillColor: "transparent"; PathSvg { path: "M9.6 6.4 Q9 3.8 6.8 3 M10.4 6.4 Q11 3.8 13.2 3" } } }
}
