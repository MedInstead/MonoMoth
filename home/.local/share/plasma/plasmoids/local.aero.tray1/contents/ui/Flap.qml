import QtQuick
import QtQuick.Shapes
// The moth of the application launcher (the same drawing as the icon monomoth-launcher), able to flap
Item {
    id: m
    property color ink: "#dcdcdc"
    property real fold: 0                   // 0: wings spread, 1: folded
    property real lift: 0
    readonly property bool busy: beat.running
    function flap() { beat.restart() }
    component Up: NumberAnimation { target: m; property: "fold"; duration: 75; easing.type: Easing.OutQuad }
    component Down: NumberAnimation { target: m; property: "fold"; to: 0; duration: 85; easing.type: Easing.InOutQuad }
    ParallelAnimation {
        id: beat
        SequentialAnimation { Up { to: 0.75 } Down { } Up { to: 0.75 } Down { } Up { to: 0.6 } Down { } Up { to: 0.35 } Down { duration: 190; easing.type: Easing.OutBack } }
        SequentialAnimation {
            NumberAnimation { target: m; property: "lift"; to: 3.5; duration: 230; easing.type: Easing.OutSine }
            NumberAnimation { target: m; property: "lift"; to: 0; duration: 440; easing.type: Easing.InOutSine }
        }
    }
    component Part: Shape { width: 48; height: 48; preferredRendererType: Shape.CurveRenderer }
    component Fill: ShapePath { strokeWidth: -1; fillColor: m.ink; fillRule: ShapePath.OddEvenFill }
    Item {
        width: 48; height: 48
        transform: [ Translate { y: -m.lift }, Scale { xScale: m.width / 48; yScale: m.height / 48 } ]
        Part { // right wings
            transform: Scale { origin.x: 25.5; origin.y: 24; xScale: 1 - m.fold; yScale: 1 + m.fold * 0.08 }
            Fill { PathSvg { path: "M27.6 17.2 C31 10.6 38.6 6.6 47 7.4 C47.4 14.6 43.4 22.8 36.4 25.6 C33 26.9 29.6 26.4 27.4 24.2 Z M39.4 11.6 a2.7 2.7 0 1 0 0.01 0 Z M30 21.4 C33.6 22.6 38 21.2 41 18 C38.4 22.6 33.8 24.6 30 23 Z" } }
            Fill { PathSvg { path: "M27 26.4 C30.6 28.6 35 28.6 39 27.2 C41.2 32.4 38.4 39.4 32.8 42 C29.8 39.4 27.6 35 26.6 30.8 Z M33.6 30.8 a2 2 0 1 0 0.01 0 Z" } }
        }
        Part { // left wings
            transform: Scale { origin.x: 22.5; origin.y: 24; xScale: 1 - m.fold; yScale: 1 + m.fold * 0.08 }
            Fill { PathSvg { path: "M20.4 17.2 C17 10.6 9.4 6.6 1 7.4 C0.6 14.6 4.6 22.8 11.6 25.6 C15 26.9 18.4 26.4 20.6 24.2 Z M8.6 11.6 a2.7 2.7 0 1 0 0.01 0 Z M18 21.4 C14.4 22.6 10 21.2 7 18 C9.6 22.6 14.2 24.6 18 23 Z" } }
            Fill { PathSvg { path: "M21 26.4 C17.4 28.6 13 28.6 9 27.2 C6.8 32.4 9.6 39.4 15.2 42 C18.2 39.4 20.4 35 21.4 30.8 Z M14.4 30.8 a2 2 0 1 0 0.01 0 Z" } }
        }
        Part { // skull, tail, feelers
            Fill { PathSvg { path: "M24 12.4 C27.2 12.4 29 14.6 29 17.4 C29 19.4 28.2 20.6 27 21.4 L26.6 24.2 L21.4 24.2 L21 21.4 C19.8 20.6 19 19.4 19 17.4 C19 14.6 20.8 12.4 24 12.4 Z M21.9 16.2 a1.5 1.7 0 1 0 0.01 0 Z M26.1 16.2 a1.5 1.7 0 1 0 0.01 0 Z M24 19.9 L23.2 21.5 L24.8 21.5 Z" } }
            Fill { PathSvg { path: "M21.8 25.6 H26.2 L26 28.6 H22 Z M22.1 29.8 H25.9 L25.6 32.8 H22.4 Z M22.6 34 H25.4 L24 39.6 Z" } }
            ShapePath { strokeColor: m.ink; strokeWidth: 1.7; capStyle: ShapePath.RoundCap; fillColor: "transparent"; PathSvg { path: "M22.6 12 C21.8 8.4 19.4 5.4 15.6 4 M25.4 12 C26.2 8.4 28.6 5.4 32.4 4" } }
        }
    }
}
