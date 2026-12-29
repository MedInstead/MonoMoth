import QtQuick
import QtQuick.Shapes
// Here the island is a glass capsule floating a little below the top edge, in the place of the panel's own pill.
Shape {
    id: n
    property real cx: width / 2
    property real w: 130
    property real h: 44             // measured from the top of the screen
    property real r: 18
    property real f: 0
    property real gap: 8
    property color fill: A.ground(0.8)
    readonly property real l: cx - w / 2
    readonly property real e: cx + w / 2
    readonly property real q: Math.min(r, (h - gap) / 2)
    readonly property var c: A.glass(Math.min(1, fill.a * 1.1))
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeWidth: 1.2; strokeColor: A.edge
        fillGradient: LinearGradient { x1: 0; x2: 0; y1: n.gap; y2: n.h
            GradientStop { position: 0; color: n.c[0] } GradientStop { position: 0.47; color: n.c[1] } GradientStop { position: 0.53; color: n.c[2] } GradientStop { position: 1; color: n.c[3] } }
        startX: n.l + n.q; startY: n.gap
        PathLine { x: n.e - n.q; y: n.gap }
        PathArc { x: n.e; y: n.gap + n.q; radiusX: n.q; radiusY: n.q }
        PathLine { x: n.e; y: n.h - n.q }
        PathArc { x: n.e - n.q; y: n.h; radiusX: n.q; radiusY: n.q }
        PathLine { x: n.l + n.q; y: n.h }
        PathArc { x: n.l; y: n.h - n.q; radiusX: n.q; radiusY: n.q }
        PathLine { x: n.l; y: n.gap + n.q }
        PathArc { x: n.l + n.q; y: n.gap; radiusX: n.q; radiusY: n.q }
    }
}
