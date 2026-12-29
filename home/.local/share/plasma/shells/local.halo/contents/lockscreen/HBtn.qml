import QtQuick
// A word in brackets that lights up
HT {
    id: b
    property string label: ""
    signal clicked()
    text: "[ " + label + " ]"
    font.letterSpacing: px * 0.12
    opacity: !enabled ? 0.3 : (m.containsMouse || activeFocus) ? 1 : 0.62
    Behavior on opacity { NumberAnimation { duration: 160 } }
    activeFocusOnTab: visible
    Accessible.role: Accessible.Button
    Accessible.name: label
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    Keys.onSpacePressed: clicked()
    MouseArea { id: m; anchors.fill: parent; anchors.margins: -b.px * 0.5; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.clicked() }
}
