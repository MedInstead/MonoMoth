import QtQuick
import QtQuick.Shapes
// Black shape hanging from the top edge, with flared shoulders and rounded lower corners.
Shape {
    id: n
    property real cx: width / 2      // horizontal centre of the notch
    property real w: 130
    property real h: 30
    property real r: 11              // lower corners
    property real f: 7               // shoulders
    property color fill: "#0b0b0d"
    readonly property real l: cx - w / 2
    readonly property real e: cx + w / 2
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        fillColor: n.fill; strokeWidth: 0; strokeColor: "transparent"
        startX: n.l - n.f; startY: 0
        PathArc { x: n.l; y: n.f; radiusX: n.f; radiusY: n.f }
        PathLine { x: n.l; y: n.h - n.r }
        PathArc { x: n.l + n.r; y: n.h; radiusX: n.r; radiusY: n.r; direction: PathArc.Counterclockwise }
        PathLine { x: n.e - n.r; y: n.h }
        PathArc { x: n.e; y: n.h - n.r; radiusX: n.r; radiusY: n.r; direction: PathArc.Counterclockwise }
        PathLine { x: n.e; y: n.f }
        PathArc { x: n.e + n.f; y: 0; radiusX: n.f; radiusY: n.f }
        PathLine { x: n.l - n.f; y: 0 }
    }
}
