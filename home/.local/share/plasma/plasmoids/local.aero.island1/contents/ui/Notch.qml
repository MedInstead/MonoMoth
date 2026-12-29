import QtQuick
import QtQuick.Shapes
// Glass hanging from the top edge of the screen: flared shoulders, rounded lower corners.
Shape {
    id: n
    property real cx: width / 2
    property real w: 130
    property real h: 36
    property real r: 18             // lower corners
    property real f: 0              // shoulders
    property color fill: A.ground(0.8)
    readonly property real l: cx - w / 2
    readonly property real e: cx + w / 2
    readonly property var c: A.glass(Math.min(1, fill.a * 1.1))
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeWidth: -1
        fillGradient: LinearGradient { x1: 0; x2: 0; y1: 0; y2: n.h
            GradientStop { position: 0; color: n.c[0] } GradientStop { position: 0.47; color: n.c[1] } GradientStop { position: 0.53; color: n.c[2] } GradientStop { position: 1; color: n.c[3] } }
        PathSvg { path: n.line + " Z" }
    }
    ShapePath { fillColor: "transparent"; strokeWidth: 1.2; strokeColor: A.edge; PathSvg { path: n.line } } // no line along the screen edge
    readonly property string line: {
        const l = n.l, e = n.e, r = n.r, f = n.f, h = n.h;
        return `M ${l - f} 0 Q ${l} 0 ${l} ${f} L ${l} ${h - r} A ${r} ${r} 0 0 0 ${l + r} ${h} L ${e - r} ${h} A ${r} ${r} 0 0 0 ${e} ${h - r} L ${e} ${f} Q ${e} 0 ${e + f} 0`;
    }
}
