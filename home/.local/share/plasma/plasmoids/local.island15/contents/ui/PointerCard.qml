import QtQuick
// The mouse pointer in use. A click takes the next one, the wheel goes both ways; the marks show how many there are.
Rectangle {
    id: c
    property url pic
    property string name
    property int at: 0
    property int count: 0
    property bool known: true
    signal step(int by)
    implicitHeight: 56
    radius: 3
    color: Qt.rgba(0.95, 0.95, 0.95, m.pressed ? 0.24 : (m.containsMouse ? 0.15 : 0.08))
    Behavior on color { ColorAnimation { duration: 140 } }
    onNameChanged: arrive.restart()
    ParallelAnimation {
        id: arrive
        NumberAnimation { target: show; property: "opacity"; from: 0; to: 1; duration: 220 }
        NumberAnimation { target: slide; property: "x"; from: 14; to: 0; duration: 260; easing.type: Easing.OutCubic }
    }
    Row {
        id: show
        x: 14; anchors.verticalCenter: parent.verticalCenter
        spacing: 12
        transform: Translate { id: slide }
        Image { anchors.verticalCenter: parent.verticalCenter; width: 36; height: 36; source: c.pic; fillMode: Image.PreserveAspectFit; mipmap: true }
        T { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, c.width - 110 - marks.width); elide: Text.ElideRight; text: c.name; px: 13; strong: true }
    }
    Row {
        id: marks
        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
        spacing: 4
        Repeater { model: c.count > 1 && c.count <= 12 ? c.count : 0; Rectangle { required property int index; width: 3; height: 16; color: Qt.rgba(0.95, 0.95, 0.95, c.known && index === c.at ? 0.95 : 0.25); Behavior on color { ColorAnimation { duration: 160 } } } }
        T { visible: c.count > 12; text: (c.at + 1) + " / " + c.count; px: 11; dim: 0.7 }
    }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: c.step(1); onWheel: w => { if (w.angleDelta.y) c.step(w.angleDelta.y > 0 ? -1 : 1) } }
}
