import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami
// One line-icon set on a 20x20 grid: same weight, round ends, and the live value is part of the drawing.
Item {
    id: g
    property string kind: ""
    property real level: 0                  // 0..1, volume up to 1.5
    property bool on: true
    property bool extra: false              // charging, updates waiting, connected
    property var fallback: null
    property color ink: "#f2f2f2"
    width: 20; height: 20
    Behavior on level { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    function step(a, b) { return Math.max(0.2, Math.min(1, (level - a) / (b - a))) }

    component P: ShapePath {
        property real o: 1
        property bool solid: false
        strokeColor: Qt.rgba(g.ink.r, g.ink.g, g.ink.b, o)
        fillColor: solid ? strokeColor : "transparent"
        strokeWidth: 1.5; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
    }
    component S: Shape { anchors.fill: parent; preferredRendererType: Shape.CurveRenderer }

    Loader {
        anchors.fill: parent
        sourceComponent: ({
            volume: volume, wifi: wifi, lan: lan, battery: battery, sun: sun, bluetooth: bluetooth, hotspot: hotspot, clipboard: clipboard,
            bell: bell, phone: phone, media: media, usb: usb, screen: screen, keyboard: keyboard, camera: camera, cloud: cloud, box: box, night: night
        })[g.kind] ?? other
    }
    Component { id: volume; S {
        P { solid: g.on && g.level > 1.005; PathSvg { path: "M2.5 7.8 H5.3 L9.3 4.3 V15.7 L5.3 12.2 H2.5 Z" } }
        P { o: g.on ? g.step(0, 0.5) : 0; PathSvg { path: "M12.2 7.4 A3.7 3.7 0 0 1 12.2 12.6" } }
        P { o: g.on ? g.step(0.5, 1) : 0; PathSvg { path: "M14.7 4.9 A7.2 7.2 0 0 1 14.7 15.1" } }
        P { o: g.on ? 0 : 1; PathSvg { path: "M12.8 7.8 L17.2 12.2 M17.2 7.8 L12.8 12.2" } }
    } }
    Component { id: wifi; S {
        P { solid: true; strokeWidth: 1; PathSvg { path: "M10 14.9 A1 1 0 1 1 9.99 14.9 Z" } }
        P { o: g.on ? g.step(0, 0.3) : 0.25; PathSvg { path: "M7 13 A4.2 4.2 0 0 1 13 13" } }
        P { o: g.on ? g.step(0.3, 0.6) : 0.25; PathSvg { path: "M4.3 10.3 A8 8 0 0 1 15.7 10.3" } }
        P { o: g.on ? g.step(0.6, 0.85) : 0.25; PathSvg { path: "M1.7 7.6 A11.8 11.8 0 0 1 18.3 7.6" } }
        P { o: g.on ? 0 : 1; PathSvg { path: "M4 17 L16 4" } }
    } }
    Component { id: lan; S { P { PathSvg { path: "M7 3 H13 V8 H7 Z M10 8 V11.5 M4 11.5 H16 M4 11.5 V14 M16 11.5 V14 M2.5 14 H5.5 V17 H2.5 Z M14.5 14 H17.5 V17 H14.5 Z" } } } }
    Component { id: battery; Item {
        S {
            P { PathSvg { path: "M3.6 5.5 H14.4 A2 2 0 0 1 16.4 7.5 V12.5 A2 2 0 0 1 14.4 14.5 H3.6 A2 2 0 0 1 1.6 12.5 V7.5 A2 2 0 0 1 3.6 5.5 Z" } }
            P { PathSvg { path: "M18.6 8.6 V11.4" } }
        }
        Rectangle { x: 3.9; y: 7.8; height: 4.4; width: Math.max(1, 10.2 * Math.min(1, g.level)); radius: 0.8; color: g.ink; opacity: g.extra ? 0.45 : 0.95 }
        S { visible: g.extra; P { solid: true; strokeWidth: 0.6; PathSvg { path: "M9.9 5.9 L6.6 10.6 H8.8 L8.1 14.1 L11.4 9.4 H9.2 Z" } } }
    } }
    Component { id: sun; Item {
        S { P { PathSvg { path: "M13.2 10 A3.2 3.2 0 1 1 6.8 10 A3.2 3.2 0 1 1 13.2 10 Z" } } }
        Rectangle { anchors.centerIn: parent; width: 6.4 * Math.min(1, g.level); height: width; radius: width / 2; color: g.ink }
        Repeater { model: 8; Item { required property int index; x: 10; y: 10; rotation: index * 45
            Rectangle { x: -0.75; y: -6 - height; width: 1.5; height: 1.2 + 2 * Math.min(1, g.level); radius: 0.75; color: g.ink; antialiasing: true } } }
    } }
    Component { id: bluetooth; Item {
        S { P { PathSvg { path: "M5.8 6.4 L14 13.4 L10 17 V3 L14 6.6 L5.8 13.6" } } }
        Repeater { model: g.extra ? 2 : 0; Rectangle { required property int index; x: index ? 16.4 : 1.6; y: 9; width: 2; height: 2; radius: 1; color: g.ink } }
    } }
    Component { id: hotspot; S { id: hs
        property real wave: 1
        SequentialAnimation on wave { running: g.on; loops: Animation.Infinite; NumberAnimation { from: 0; to: 1; duration: 1500 } PauseAnimation { duration: 900 } onStopped: hs.wave = 1 }
        P { solid: true; strokeWidth: 1; PathSvg { path: "M10 7.3 A1 1 0 1 1 9.99 7.3 Z" } }
        P { PathSvg { path: "M10 10.5 V17 M7 17 H13" } }
        P { o: Math.min(1, 0.3 + 1.4 * hs.wave); PathSvg { path: "M7 5.4 A4.2 4.2 0 0 0 7 11.2 M13 5.4 A4.2 4.2 0 0 1 13 11.2" } }
        P { o: Math.max(0.25, Math.min(1, 2 * hs.wave - 0.7)); PathSvg { path: "M4.4 2.8 A7.9 7.9 0 0 0 4.4 13.8 M15.6 2.8 A7.9 7.9 0 0 1 15.6 13.8" } }
    } }
    Component { id: clipboard; S { P { PathSvg { path: "M7.3 4.3 H5.8 A1.5 1.5 0 0 0 4.3 5.8 V15.8 A1.5 1.5 0 0 0 5.8 17.3 H14.2 A1.5 1.5 0 0 0 15.7 15.8 V5.8 A1.5 1.5 0 0 0 14.2 4.3 H12.7 M7.3 2.7 H12.7 V5.9 H7.3 Z M7.5 9.6 H12.5 M7.5 13 H10.8" } } } }
    Component { id: bell; S { P { PathSvg { path: "M4 14 C5.6 12.4 5.4 10.6 5.4 8.6 A4.6 4.6 0 0 1 14.6 8.6 C14.6 10.6 14.4 12.4 16 14 Z M8.4 16.6 Q10 18 11.6 16.6 M10 4 V2.6" } } } }
    Component { id: phone; S { P { PathSvg { path: "M7 2.6 H13 A1.4 1.4 0 0 1 14.4 4 V16 A1.4 1.4 0 0 1 13 17.4 H7 A1.4 1.4 0 0 1 5.6 16 V4 A1.4 1.4 0 0 1 7 2.6 Z M9 14.8 H11" } } } }
    Component { id: media; S { P { PathSvg { path: "M7.6 14.6 V4.4 L15.6 3 V13 M7.6 14.6 A2.2 1.8 0 1 1 7.59 14.4 M15.6 13 A2.2 1.8 0 1 1 15.59 12.8" } } } }
    Component { id: usb; S { P { PathSvg { path: "M6 8 H14 V16.4 A1 1 0 0 1 13 17.4 H7 A1 1 0 0 1 6 16.4 Z M7.6 8 V2.8 H12.4 V8 M9.2 5.2 V5.3 M10.8 5.2 V5.3" } } } }
    Component { id: screen; S { P { PathSvg { path: "M3.4 3.6 H16.6 A1.2 1.2 0 0 1 17.8 4.8 V12.4 A1.2 1.2 0 0 1 16.6 13.6 H3.4 A1.2 1.2 0 0 1 2.2 12.4 V4.8 A1.2 1.2 0 0 1 3.4 3.6 Z M10 13.6 V16.8 M6.8 16.8 H13.2" } } } }
    Component { id: keyboard; S { P { PathSvg { path: "M3 5.4 H17 A1.2 1.2 0 0 1 18.2 6.6 V13.4 A1.2 1.2 0 0 1 17 14.6 H3 A1.2 1.2 0 0 1 1.8 13.4 V6.6 A1.2 1.2 0 0 1 3 5.4 Z M5 8.6 V8.7 M8.3 8.6 V8.7 M11.7 8.6 V8.7 M15 8.6 V8.7 M6.6 11.7 H13.4" } } } }
    Component { id: camera; S { P { PathSvg { path: "M2.6 5.6 H12.4 V14.4 H2.6 Z M12.4 9 L17.4 6 V14 L12.4 11" } } } }
    Component { id: cloud; S { P { PathSvg { path: "M5.8 15 A3.4 3.4 0 0 1 5.6 8.3 A4.8 4.8 0 0 1 14.8 8.8 A3.1 3.1 0 0 1 14.8 15 Z" } } } }
    Component { id: night; S { P { PathSvg { path: "M8 3 A7.2 7.2 0 1 0 17 12 A6 6 0 0 1 8 3 Z" } } } }
    Component { id: box; Item {
        S { P { PathSvg { path: "M10 2.6 L16.8 6.2 V13.8 L10 17.4 L3.2 13.8 V6.2 Z M3.2 6.2 L10 9.8 L16.8 6.2 M10 9.8 V17.4" } } }
        Rectangle { visible: g.extra; x: 14.2; y: 0.8; width: 5; height: 5; radius: 2.5; color: g.ink }
    } }
    Component { id: other; Kirigami.Icon { anchors.fill: parent; anchors.margins: 1; source: g.fallback ?? "application-x-executable"; isMask: true; color: g.ink } }
}
