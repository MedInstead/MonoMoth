import QtQuick
// One of the mouse pointers to pick from; the one in use has a bright frame.
Rectangle {
    id: c
    property url pic
    property string name
    property bool on: false
    signal clicked()
    implicitHeight: 56
    radius: 3
    color: Qt.rgba(0.95, 0.95, 0.95, m.pressed ? 0.24 : (m.containsMouse ? 0.15 : (on ? 0.13 : 0.06)))
    border { width: 1; color: Qt.rgba(0.95, 0.95, 0.95, on ? 0.85 : 0) }
    Behavior on color { ColorAnimation { duration: 140 } }
    Row {
        anchors.centerIn: parent
        spacing: 10
        Image { anchors.verticalCenter: parent.verticalCenter; width: 36; height: 36; source: c.pic; sourceSize: Qt.size(96, 96); mipmap: true; opacity: c.on ? 1 : 0.7 }
        T { anchors.verticalCenter: parent.verticalCenter; text: c.name; px: 12; strong: c.on; dim: c.on ? 1 : 0.65 }
    }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: c.clicked() }
}
