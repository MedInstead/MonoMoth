import QtQuick
// A small gel button
Gel {
    id: b
    property string label: ""
    property real px: 14
    readonly property var pal: look.pal
    signal clicked()
    Look { id: look }
    implicitWidth: t.implicitWidth + px * 2; implicitHeight: px * 2.1
    width: implicitWidth; height: implicitHeight
    radius: height / 2
    readonly property bool hot: m.containsMouse || activeFocus
    a: hot ? pal.fill0 : pal.btn0; b: hot ? pal.fill1 : pal.btn1; c: hot ? pal.fill1 : pal.btn2; d: hot ? pal.fill0 : pal.btn3
    border { width: 1; color: hot ? "#ffffff" : pal.btnBorder }
    opacity: enabled ? 1 : 0.4
    scale: m.pressed ? 0.95 : 1
    Behavior on scale { NumberAnimation { duration: 90 } }
    HT { id: t; anchors.centerIn: parent; px: b.px; font.weight: Font.DemiBold; style: Text.Normal; text: b.label; color: b.hot ? "#ffffff" : b.pal.btnText }
    activeFocusOnTab: visible
    Accessible.role: Accessible.Button
    Accessible.name: label
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    Keys.onSpacePressed: clicked()
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.clicked() }
}
